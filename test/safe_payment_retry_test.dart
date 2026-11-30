import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart' hide Response;

import 'package:factoryone/core/api/api_client.dart';
import 'package:factoryone/core/api/api_exception.dart';
import 'package:factoryone/core/utils/payment_request.dart';
import 'package:factoryone/features/collections/controllers/receive_payment_controller.dart';
import 'package:factoryone/features/collections/repositories/collection_repository.dart';
import 'package:factoryone/features/orders/repositories/order_repository.dart';

class CapturingPaymentAdapter implements HttpClientAdapter {
  CapturingPaymentAdapter({
    this.responseData,
    this.error,
    this.statusCode = 200,
    this.responseMessage,
  });

  dynamic responseData;
  DioException? error;
  int statusCode;
  String? responseMessage;
  Map<String, dynamic>? capturedData;
  RequestOptions? capturedOptions;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    capturedOptions = options;
    capturedData = options.data as Map<String, dynamic>?;

    if (error != null) throw error!;

    return ResponseBody.fromString(
      jsonEncode({
        'success': statusCode >= 200 && statusCode < 300,
        if (responseMessage != null) 'message': responseMessage,
        'data': responseData,
      }),
      statusCode,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

ApiClient _apiClientFor(CapturingPaymentAdapter adapter) {
  final dio = Dio(BaseOptions(baseUrl: 'http://test.local'));
  dio.httpClientAdapter = adapter;
  return ApiClient(customDio: dio, readToken: () async => 'test-token');
}

CollectionRepository _receiptRepo(CapturingPaymentAdapter adapter) {
  return CollectionRepository(
    apiClient: _apiClientFor(adapter),
    userIdProvider: () => 'user-1',
  );
}

OrderRepository _orderRepo(CapturingPaymentAdapter adapter) {
  return OrderRepository(
    apiClient: _apiClientFor(adapter),
    userIdProvider: () => 'user-1',
  );
}

DioException _timeout() {
  return DioException(
    requestOptions: RequestOptions(path: '', method: 'POST'),
    type: DioExceptionType.receiveTimeout,
    error: 'The request timed out.',
  );
}

Map<String, dynamic> _receiptData() {
  return {
    'receipt': {
      'id': 8,
      'receipt_no': 'RC-000008',
      'customer_id': 7,
      'amount': '100.00',
      'method': 'cash',
      'created_at': '2026-11-30T10:05:00.000Z',
    },
    'allocations': [],
    'customer_outstanding_after': '0.00',
  };
}

Map<String, dynamic> _paymentData() {
  return {
    'id': 9,
    'order_id': 10,
    'customer_id': 7,
    'amount': '100.00',
    'method': 'cash',
    'outstanding_amount': '0.00',
  };
}

String _requestId(Map<String, dynamic>? payload) {
  final id = payload?['request_id'];
  expect(id, isA<String>());
  return id as String;
}

Future<void> _expectApiFailure(Future<dynamic> Function() action) async {
  try {
    await action();
    fail('Expected the payment request to fail.');
  } on ApiException {
    // Expected.
  }
}

void main() {
  setUp(() {
    Get.reset();
    PendingPaymentRequestStore.instance.clearAll();
  });

  tearDown(() {
    Get.reset();
    PendingPaymentRequestStore.instance.clearAll();
  });

  group('Receipt payment request_id retry safety', () {
    test('retry after timeout sends the same request_id', () async {
      final first = CapturingPaymentAdapter(error: _timeout());
      await _expectApiFailure(() => _receiptRepo(first).createReceipt(
            7,
            amount: '100.00',
            method: 'cash',
          ));
      final firstId = _requestId(first.capturedData);

      final retry = CapturingPaymentAdapter(responseData: _receiptData());
      await _receiptRepo(retry).createReceipt(
        7,
        amount: '100.00',
        method: 'cash',
      );

      expect(_requestId(retry.capturedData), firstId);
      expect(retry.capturedData?['amount'], '100.00');
    });

    test('reopened sheet sends the same request_id for 100 and 100.00', () async {
      final first = CapturingPaymentAdapter(error: _timeout());
      await _expectApiFailure(() => _receiptRepo(first).createReceipt(
            7,
            amount: '100',
            method: 'cash',
          ));
      final firstId = _requestId(first.capturedData);

      final reopened = CapturingPaymentAdapter(responseData: _receiptData());
      await _receiptRepo(reopened).createReceipt(
        7,
        amount: '100.00',
        method: 'cash',
      );

      expect(_requestId(reopened.capturedData), firstId);
      expect(reopened.capturedData?['amount'], '100.00');
    });

    test('changed amount sends a new request_id', () async {
      final first = CapturingPaymentAdapter(error: _timeout());
      await _expectApiFailure(() => _receiptRepo(first).createReceipt(
            7,
            amount: '100.00',
            method: 'cash',
          ));
      final firstId = _requestId(first.capturedData);

      final changed = CapturingPaymentAdapter(responseData: _receiptData());
      await _receiptRepo(changed).createReceipt(
        7,
        amount: '101.00',
        method: 'cash',
      );

      expect(_requestId(changed.capturedData), isNot(firstId));
    });

    test('success then an identical payment sends a new request_id', () async {
      final first = CapturingPaymentAdapter(responseData: _receiptData());
      await _receiptRepo(first).createReceipt(
        7,
        amount: '100.00',
        method: 'cash',
      );
      final firstId = _requestId(first.capturedData);

      final second = CapturingPaymentAdapter(responseData: _receiptData());
      await _receiptRepo(second).createReceipt(
        7,
        amount: '100.00',
        method: 'cash',
      );

      expect(_requestId(second.capturedData), isNot(firstId));
    });
  });

  group('Order payment request_id retry safety', () {
    test('retry after timeout sends the same request_id', () async {
      final first = CapturingPaymentAdapter(error: _timeout());
      await _expectApiFailure(() => _orderRepo(first).recordPayment(
            10,
            amount: '100.00',
            method: 'cash',
          ));
      final firstId = _requestId(first.capturedData);

      final retry = CapturingPaymentAdapter(responseData: _paymentData());
      await _orderRepo(retry).recordPayment(
        10,
        amount: '100.00',
        method: 'cash',
      );

      expect(_requestId(retry.capturedData), firstId);
      expect(retry.capturedData?['amount'], '100.00');
    });

    test('reopened sheet sends the same request_id for 100 and 100.00', () async {
      final first = CapturingPaymentAdapter(error: _timeout());
      await _expectApiFailure(() => _orderRepo(first).recordPayment(
            10,
            amount: '100',
            method: 'cash',
          ));
      final firstId = _requestId(first.capturedData);

      final reopened = CapturingPaymentAdapter(responseData: _paymentData());
      await _orderRepo(reopened).recordPayment(
        10,
        amount: '100.00',
        method: 'cash',
      );

      expect(_requestId(reopened.capturedData), firstId);
      expect(reopened.capturedData?['amount'], '100.00');
    });

    test('changed amount sends a new request_id', () async {
      final first = CapturingPaymentAdapter(error: _timeout());
      await _expectApiFailure(() => _orderRepo(first).recordPayment(
            10,
            amount: '100.00',
            method: 'cash',
          ));
      final firstId = _requestId(first.capturedData);

      final changed = CapturingPaymentAdapter(responseData: _paymentData());
      await _orderRepo(changed).recordPayment(
        10,
        amount: '101.00',
        method: 'cash',
      );

      expect(_requestId(changed.capturedData), isNot(firstId));
    });

    test('success then an identical payment sends a new request_id', () async {
      final first = CapturingPaymentAdapter(responseData: _paymentData());
      await _orderRepo(first).recordPayment(
        10,
        amount: '100.00',
        method: 'cash',
      );
      final firstId = _requestId(first.capturedData);

      final second = CapturingPaymentAdapter(responseData: _paymentData());
      await _orderRepo(second).recordPayment(
        10,
        amount: '100.00',
        method: 'cash',
      );

      expect(_requestId(second.capturedData), isNot(firstId));
    });
  });

  group('Payment error classification', () {
    test('request_id 409 does not trigger the open-balance conflict dialog', () async {
      final conflict = CapturingPaymentAdapter(
        statusCode: 409,
        responseMessage: 'request_id already used for a different request',
      );
      final controller = ReceivePaymentController(
        repository: _receiptRepo(conflict),
      );

      final result = await controller.submitReceipt(
        7,
        amount: '100.00',
        method: 'cash',
      );

      expect(result, isNull);
      expect(controller.conflictOpenBalance.value, isNull);
      expect(controller.conflictRequested.value, isNull);
      expect(controller.errorMessage.value, contains('request_id already used'));
    });

    test('unknown network outcome uses the confirmation warning message', () {
      final error = DioException(
        requestOptions: RequestOptions(path: '', method: 'POST'),
        type: DioExceptionType.connectionError,
        error: 'Connection failed',
      );

      final exception = ApiException.fromDioException(error);
      expect(isUnconfirmedPaymentFailure(exception), isTrue);
      expect(unconfirmedPaymentMessage, contains("Couldn't confirm the payment"));
    });
  });
}
