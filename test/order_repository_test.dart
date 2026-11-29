import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:factoryone/core/api/api_client.dart';
import 'package:factoryone/features/orders/models/order_payment_payload.dart';
import 'package:factoryone/features/orders/repositories/order_repository.dart';

class FakeHttpClientAdapter implements HttpClientAdapter {
  RequestOptions? capturedOptions;
  dynamic capturedData;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    capturedOptions = options;
    capturedData = options.data;

    final responseBody = jsonEncode({
      'success': true,
      'data': {
        'id': 1,
        'order_no': 'SO-000001',
        'customer_id': 7,
        'warehouse_id': 1,
        'status': 'confirmed',
        'total_amount': '190000.00',
        'created_by': 5,
        'created_at': '2026-11-28T05:30:48.123Z',
      },
      'message': 'Sales order confirmed successfully'
    });

    return ResponseBody.fromString(
      responseBody,
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  group('OrderRepository confirmOrder payload tests with HttpClientAdapter', () {
    test('confirmOrder with payment sends exact contract payload with no nesting', () async {
      final fakeAdapter = FakeHttpClientAdapter();
      final dio = Dio()..httpClientAdapter = fakeAdapter;
      final apiClient = ApiClient(customDio: dio, readToken: () async => null);
      final repo = OrderRepository(apiClient: apiClient);

      final body = buildConfirmPayload(
        collectPayment: true,
        amount: '50000.00',
        method: 'bank',
        reference: 'REF-1',
      );

      await repo.confirmOrder(1, body: body);

      expect(fakeAdapter.capturedData, isNotNull);
      expect(fakeAdapter.capturedData, {
        'initial_payment': {
          'amount': '50000.00',
          'method': 'bank',
          'reference': 'REF-1',
        }
      });
      expect(fakeAdapter.capturedData['initial_payment'].containsKey('initial_payment'), isFalse);
    });

    test('confirmOrder without payment sends null data', () async {
      final fakeAdapter = FakeHttpClientAdapter();
      final dio = Dio()..httpClientAdapter = fakeAdapter;
      final apiClient = ApiClient(customDio: dio, readToken: () async => null);
      final repo = OrderRepository(apiClient: apiClient);

      final body = buildConfirmPayload(
        collectPayment: false,
        amount: '',
        method: 'cash',
      );

      await repo.confirmOrder(1, body: body);

      expect(fakeAdapter.capturedData, isNull);
    });

    test('confirmOrder with empty reference omits reference field', () async {
      final fakeAdapter = FakeHttpClientAdapter();
      final dio = Dio()..httpClientAdapter = fakeAdapter;
      final apiClient = ApiClient(customDio: dio, readToken: () async => null);
      final repo = OrderRepository(apiClient: apiClient);

      final body = buildConfirmPayload(
        collectPayment: true,
        amount: '50000.00',
        method: 'cash',
        reference: '   ',
      );

      await repo.confirmOrder(1, body: body);

      expect(fakeAdapter.capturedData, isNotNull);
      expect(fakeAdapter.capturedData, {
        'initial_payment': {
          'amount': '50000.00',
          'method': 'cash',
        }
      });
      expect(fakeAdapter.capturedData['initial_payment'].containsKey('reference'), isFalse);
    });
  });
}
