// ignore_for_file: deprecated_member_use
import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:factoryone/core/api/api_client.dart';
import 'package:factoryone/core/constants/app_config.dart';
import 'package:factoryone/core/utils/server_wakeup.dart';
import 'package:factoryone/features/auth/repositories/health_repository.dart';

class FakeHealthHttpClientAdapter implements HttpClientAdapter {
  RequestOptions? capturedOptions;
  int statusCode = 200;
  Map<String, dynamic>? responseJson;
  bool shouldThrowTimeout = false;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    capturedOptions = options;

    if (shouldThrowTimeout) {
      throw DioException(
        requestOptions: options,
        type: DioExceptionType.connectionTimeout,
        error: 'Connection timed out',
      );
    }

    final body = jsonEncode(responseJson ?? {
      'success': true,
      'data': {'status': 'ok'}
    });

    return ResponseBody.fromString(
      body,
      statusCode,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  group('waitForServer helper tests', () {
    test('succeeds on first try without calling sleep', () async {
      int callCount = 0;
      int sleepCount = 0;

      final result = await waitForServer(
        () async {
          callCount++;
          return true;
        },
        maxAttempts: 6,
        delay: const Duration(seconds: 8),
        sleep: (duration) async {
          sleepCount++;
        },
      );

      expect(result, isTrue);
      expect(callCount, 1);
      expect(sleepCount, 0);
    });

    test('fails twice then succeeds (assert call count 3 and that sleep was called twice with delay)', () async {
      int callCount = 0;
      final recordedSleepDurations = <Duration>[];

      final result = await waitForServer(
        () async {
          callCount++;
          if (callCount < 3) return false;
          return true;
        },
        maxAttempts: 6,
        delay: const Duration(seconds: 8),
        sleep: (duration) async {
          recordedSleepDurations.add(duration);
        },
      );

      expect(result, isTrue);
      expect(callCount, 3);
      expect(recordedSleepDurations.length, 2);
      expect(recordedSleepDurations[0], const Duration(seconds: 8));
      expect(recordedSleepDurations[1], const Duration(seconds: 8));
    });

    test('fails all 6 attempts returns false with 6 calls', () async {
      int callCount = 0;
      int sleepCount = 0;

      final result = await waitForServer(
        () async {
          callCount++;
          return false;
        },
        maxAttempts: 6,
        delay: const Duration(seconds: 8),
        sleep: (duration) async {
          sleepCount++;
        },
      );

      expect(result, isFalse);
      expect(callCount, 6);
      expect(sleepCount, 5); // Sleep between attempts: 1->2, 2->3, 3->4, 4->5, 5->6 (none after 6)
    });

    test('check() throwing counts as a failed attempt', () async {
      int callCount = 0;
      int sleepCount = 0;

      final result = await waitForServer(
        () async {
          callCount++;
          if (callCount == 1) {
            throw Exception('Network unreachable');
          }
          return true;
        },
        maxAttempts: 6,
        delay: const Duration(seconds: 8),
        sleep: (duration) async {
          sleepCount++;
        },
      );

      expect(result, isTrue);
      expect(callCount, 2);
      expect(sleepCount, 1);
    });
  });

  group('HealthRepository tests through fake HttpClientAdapter', () {
    test('calls path /health and returns true on 200 with documented body {"success":true,"data":{"status":"ok"}}', () async {
      final adapter = FakeHealthHttpClientAdapter();
      final dio = Dio()..httpClientAdapter = adapter;
      final apiClient = ApiClient(customDio: dio, readToken: () async => null);
      final repo = HealthRepository(apiClient: apiClient);

      final isHealthy = await repo.checkHealth();

      expect(adapter.capturedOptions, isNotNull);
      expect(adapter.capturedOptions!.path, '/health');
      expect(adapter.capturedOptions!.method, 'GET');
      expect(isHealthy, isTrue);
    });

    test('returns false on 503 status code', () async {
      final adapter = FakeHealthHttpClientAdapter()
        ..statusCode = 503
        ..responseJson = {'success': false, 'message': 'Service Unavailable'};
      final dio = Dio(BaseOptions(validateStatus: (s) => true))..httpClientAdapter = adapter;
      final apiClient = ApiClient(customDio: dio, readToken: () async => null);
      final repo = HealthRepository(apiClient: apiClient);

      final isHealthy = await repo.checkHealth();
      expect(isHealthy, isFalse);
    });

    test('returns false on timeout exception', () async {
      final adapter = FakeHealthHttpClientAdapter()..shouldThrowTimeout = true;
      final dio = Dio()..httpClientAdapter = adapter;
      final apiClient = ApiClient(customDio: dio, readToken: () async => null);
      final repo = HealthRepository(apiClient: apiClient);

      final isHealthy = await repo.checkHealth();
      expect(isHealthy, isFalse);
    });

    test('returns false when status in body is not ok', () async {
      final adapter = FakeHealthHttpClientAdapter()
        ..responseJson = {
          'success': true,
          'data': {'status': 'starting'}
        };
      final dio = Dio()..httpClientAdapter = adapter;
      final apiClient = ApiClient(customDio: dio, readToken: () async => null);
      final repo = HealthRepository(apiClient: apiClient);

      final isHealthy = await repo.checkHealth();
      expect(isHealthy, isFalse);
    });

    test('health check skips token reading via skipAuth extra', () async {
      final adapter = FakeHealthHttpClientAdapter();
      final dio = Dio()..httpClientAdapter = adapter;
      var tokenReadCount = 0;
      final apiClient = ApiClient(
        customDio: dio,
        readToken: () async {
          tokenReadCount++;
          return 'saved-token';
        },
      );
      final repo = HealthRepository(apiClient: apiClient);

      final isHealthy = await repo.checkHealth();

      expect(isHealthy, isTrue);
      expect(tokenReadCount, 0);
      expect(adapter.capturedOptions!.extra['skipAuth'], isTrue);
      expect(adapter.capturedOptions!.headers['Authorization'], isNull);
    });

    test('a failing token reader does not fail the request', () async {
      final adapter = FakeHealthHttpClientAdapter();
      final dio = Dio()..httpClientAdapter = adapter;
      final apiClient = ApiClient(
        customDio: dio,
        readToken: () async => throw StateError('secure storage unavailable'),
      );

      final response = await apiClient.dio.get<dynamic>('/some-endpoint');

      expect(response.statusCode, 200);
      expect(adapter.capturedOptions!.path, '/some-endpoint');
    });
  });

  group('AppConfig resolution rules', () {
    test('release + empty env = missing and no localhost fallback', () {
      final url = resolveApiBaseUrl(isRelease: true, envValue: '');
      expect(url, isEmpty);

      final missing = url.trim().isEmpty;
      expect(missing, isTrue);
    });

    test('debug + empty env = 10.0.2.2 fallback for android, localhost for non-android', () {
      final androidUrl = resolveApiBaseUrl(isRelease: false, envValue: '', isAndroid: true);
      expect(androidUrl, 'http://10.0.2.2:3000/api/v1');

      final webUrl = resolveApiBaseUrl(isRelease: false, envValue: '', isAndroid: false);
      expect(webUrl, 'http://localhost:3000/api/v1');
    });

    test('explicit env value always wins in both debug and release', () {
      const explicit = 'https://factoryone-backend.onrender.com/api/v1';

      final releaseUrl = resolveApiBaseUrl(isRelease: true, envValue: explicit);
      expect(releaseUrl, explicit);

      final debugUrl = resolveApiBaseUrl(isRelease: false, envValue: explicit);
      expect(debugUrl, explicit);
    });

    test('showDemoAccounts true for debug mode regardless of URL', () {
      expect(
        resolveShowDemoAccounts(
          isRelease: false,
          baseUrl: 'https://factoryone-backend.onrender.com/api/v1',
          envValue: '',
        ),
        isTrue,
      );
    });

    test('showDemoAccounts true for localhost or 10.0.2.2 in release mode', () {
      expect(
        resolveShowDemoAccounts(
          isRelease: true,
          baseUrl: 'http://localhost:3000/api/v1',
          envValue: '',
        ),
        isTrue,
      );

      expect(
        resolveShowDemoAccounts(
          isRelease: true,
          baseUrl: 'http://10.0.2.2:3000/api/v1',
          envValue: '',
        ),
        isTrue,
      );
    });

    test('showDemoAccounts false for https://factoryone-backend.onrender.com/api/v1 in release', () {
      expect(
        resolveShowDemoAccounts(
          isRelease: true,
          baseUrl: 'https://factoryone-backend.onrender.com/api/v1',
          envValue: 'https://factoryone-backend.onrender.com/api/v1',
        ),
        isFalse,
      );
    });
  });

  group('ApiClient BaseOptions timeouts', () {
    test('default ApiClient has connectTimeout 30s and receiveTimeout 70s', () {
      final client = ApiClient();
      expect(client.dio.options.connectTimeout, const Duration(seconds: 30));
      expect(client.dio.options.receiveTimeout, const Duration(seconds: 70));
    });

    test('customDio baseUrl is preserved without overwriting', () {
      final custom = Dio(BaseOptions(baseUrl: 'https://custom.backend.com/api/v1'));
      final client = ApiClient(customDio: custom);
      expect(client.dio.options.baseUrl, 'https://custom.backend.com/api/v1');
    });
  });
}
