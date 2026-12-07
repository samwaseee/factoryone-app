// ignore: deprecated_member_use
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:decimal/decimal.dart';
import 'package:dio/dio.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart' hide Response;

import 'package:factoryone/core/api/api_client.dart';
import 'package:factoryone/core/constants/app_roles.dart';
import 'package:factoryone/core/constants/permissions.dart';
import 'package:factoryone/features/collections/controllers/receive_payment_controller.dart';
import 'package:factoryone/features/collections/models/open_order.dart';
import 'package:factoryone/features/collections/models/receipt.dart';
import 'package:factoryone/features/collections/models/receipt_payload.dart';
import 'package:factoryone/features/collections/repositories/collection_repository.dart';
import 'package:factoryone/features/collections/views/receive_payment_sheet.dart';
import 'package:factoryone/features/collections/views/record_payment_sheet.dart';
import 'package:factoryone/features/orders/models/payment.dart';
import 'package:factoryone/features/orders/repositories/order_repository.dart';

class FakeCollectionHttpClientAdapter implements HttpClientAdapter {
  RequestOptions? capturedOptions;
  dynamic capturedData;
  int statusCode = 200;
  dynamic responseData;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    capturedOptions = options;
    capturedData = options.data;

    final body = jsonEncode({
      'success': true,
      'data': responseData,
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

class FakeCollectionRepo extends CollectionRepository {
  FakeCollectionRepo({this.shouldThrow409 = false, this.shouldThrow400 = false, this.completer});
  bool shouldThrow409;
  bool shouldThrow400;
  Completer<ReceiptResult>? completer;

  @override
  Future<OpenOrdersResult> getOpenOrders(int customerId) async {
    return const OpenOrdersResult(
      items: [
        OpenOrder(id: 1, orderNo: 'SO-001', confirmedAt: '', totalAmount: '100.00', paidAmount: '0.00', outstandingAmount: '100.00'),
        OpenOrder(id: 2, orderNo: 'SO-002', confirmedAt: '', totalAmount: '200.00', paidAmount: '50.00', outstandingAmount: '150.00'),
      ],
      totalOutstanding: '250.00',
    );
  }

  @override
  Future<ReceiptResult> createReceipt(
    int customerId, {
    required String amount,
    required String method,
    String? reference,
    String? note,
  }) async {
    if (completer != null) {
      return completer!.future;
    }
    if (shouldThrow409) {
      throw DioException(
        requestOptions: RequestOptions(path: ''),
        response: Response(
          requestOptions: RequestOptions(path: ''),
          statusCode: 409,
          data: {
            'success': false,
            'message': 'Receipt exceeds the open balance',
            'data': {'open_balance': '250.00', 'requested': amount}
          },
        ),
      );
    }
    if (shouldThrow400) {
      throw DioException(
        requestOptions: RequestOptions(path: ''),
        response: Response(
          requestOptions: RequestOptions(path: ''),
          statusCode: 400,
          data: {
            'success': false,
            'message': 'Validation failed',
            'data': {
              'errors': [
                {'field': 'amount', 'message': 'Amount is invalid'}
              ]
            }
          },
        ),
      );
    }
    return ReceiptResult(
      receipt: Receipt(
        id: 8,
        receiptNo: 'RC-000008',
        customerId: customerId,
        amount: amount,
        method: method,
        reference: reference,
        createdAt: '2026-11-30T10:05:00.000Z',
      ),
      allocations: [
        const ReceiptAllocation(orderId: 41, orderNo: 'SO-000041', applied: '95000.00', orderPaidAfter: '95000.00', orderOutstandingAfter: '0.00'),
        const ReceiptAllocation(orderId: 42, orderNo: 'SO-000042', applied: '47500.00', orderPaidAfter: '47500.00', orderOutstandingAfter: '47500.00'),
      ],
      customerOutstandingAfter: '47500.00',
    );
  }
}

class FakeOverflowRepo extends CollectionRepository {
  @override
  Future<OpenOrdersResult> getOpenOrders(int customerId) async {
    return const OpenOrdersResult(
      items: [
        OpenOrder(id: 41, orderNo: 'SO-000041-VERY-LONG-ORDER-NUMBER', confirmedAt: '', totalAmount: '95000.00', paidAmount: '0.00', outstandingAmount: '95000.00'),
        OpenOrder(id: 42, orderNo: 'SO-000042-ANOTHER-VERY-LONG-ORDER-NUMBER', confirmedAt: '', totalAmount: '95000.00', paidAmount: '0.00', outstandingAmount: '95000.00'),
      ],
      totalOutstanding: '190000.00',
    );
  }

  @override
  Future<ReceiptResult> createReceipt(
    int customerId, {
    required String amount,
    required String method,
    String? reference,
    String? note,
  }) async {
    return ReceiptResult(
      receipt: Receipt(
        id: 8,
        receiptNo: 'RC-000008',
        customerId: customerId,
        amount: amount,
        method: method,
        reference: reference,
        createdAt: '2026-11-30T10:05:00.000Z',
      ),
      allocations: [
        const ReceiptAllocation(orderId: 41, orderNo: 'SO-000041-VERY-LONG-ORDER-NUMBER', applied: '95000.00', orderPaidAfter: '95000.00', orderOutstandingAfter: '0.00'),
      ],
      customerOutstandingAfter: '95000.00',
    );
  }
}

class MockOrderRepoForRecord extends OrderRepository {
  MockOrderRepoForRecord({required this.completer});
  final Completer<Payment> completer;

  @override
  Future<Payment> recordPayment(
    int orderId, {
    required String amount,
    required String method,
    String? reference,
  }) async {
    return completer.future;
  }
}

void main() {
  tearDown(() {
    Get.reset();
  });

  group('Receipts & Multi-Order Allocation Logic Tests', () {
    test('previewAllocation handles exact fit, partial, below, equal, above, decimals, and empty list', () {
      final orders = [
        const OpenOrder(id: 1, orderNo: 'SO-1', confirmedAt: '', totalAmount: '100.00', paidAmount: '0.00', outstandingAmount: '60.50'),
        const OpenOrder(id: 2, orderNo: 'SO-2', confirmedAt: '', totalAmount: '100.00', paidAmount: '0.00', outstandingAmount: '40.20'),
      ];

      // Amount below first order
      var res = previewAllocation(orders, Decimal.parse('30.00'));
      expect(res.items[0].applied, Decimal.parse('30.00'));
      expect(res.items[0].isFull, isFalse);
      expect(res.items[1].applied, Decimal.parse('0.00'));
      expect(res.remainder, Decimal.zero);

      // Exact fit first order
      res = previewAllocation(orders, Decimal.parse('60.50'));
      expect(res.items[0].applied, Decimal.parse('60.50'));
      expect(res.items[0].isFull, isTrue);
      expect(res.items[1].applied, Decimal.parse('0.00'));
      expect(res.remainder, Decimal.zero);

      // Partial second order
      res = previewAllocation(orders, Decimal.parse('80.00'));
      expect(res.items[0].applied, Decimal.parse('60.50'));
      expect(res.items[0].isFull, isTrue);
      expect(res.items[1].applied, Decimal.parse('19.50'));
      expect(res.items[1].isFull, isFalse);
      expect(res.remainder, Decimal.zero);

      // Equal to total (100.70)
      res = previewAllocation(orders, Decimal.parse('100.70'));
      expect(res.items[0].applied, Decimal.parse('60.50'));
      expect(res.items[1].applied, Decimal.parse('40.20'));
      expect(res.remainder, Decimal.zero);

      // Above total (remainder)
      res = previewAllocation(orders, Decimal.parse('120.00'));
      expect(res.items[0].applied, Decimal.parse('60.50'));
      expect(res.items[1].applied, Decimal.parse('40.20'));
      expect(res.remainder, Decimal.parse('19.30'));

      // Decimals like 0.10 + 0.20
      final decOrders = [
        const OpenOrder(id: 1, orderNo: 'SO-1', confirmedAt: '', totalAmount: '1.00', paidAmount: '0.00', outstandingAmount: '0.30'),
      ];
      res = previewAllocation(decOrders, Decimal.parse('0.30'));
      expect(res.items[0].applied, Decimal.parse('0.30'));
      expect(res.remainder, Decimal.zero);

      // Empty order list
      res = previewAllocation([], Decimal.parse('100.00'));
      expect(res.items, isEmpty);
      expect(res.remainder, Decimal.parse('100.00'));
    });

    test('previewAllocation with "0.10" and "0.20" orders and amount "0.30" vs "0.25"', () {
      final orders = [
        const OpenOrder(id: 1, orderNo: 'SO-1', confirmedAt: '', totalAmount: '1.00', paidAmount: '0.00', outstandingAmount: '0.10'),
        const OpenOrder(id: 2, orderNo: 'SO-2', confirmedAt: '', totalAmount: '1.00', paidAmount: '0.00', outstandingAmount: '0.20'),
      ];

      // Amount "0.30" -> both full, remainder zero
      var res = previewAllocation(orders, Decimal.parse('0.30'));
      expect(res.items[0].applied, Decimal.parse('0.10'));
      expect(res.items[0].isFull, isTrue);
      expect(res.items[1].applied, Decimal.parse('0.20'));
      expect(res.items[1].isFull, isTrue);
      expect(res.remainder, Decimal.zero);

      // Amount "0.25" -> first full (0.10), second partial (0.15), remainder zero
      res = previewAllocation(orders, Decimal.parse('0.25'));
      expect(res.items[0].applied, Decimal.parse('0.10'));
      expect(res.items[0].isFull, isTrue);
      expect(res.items[1].applied, Decimal.parse('0.15'));
      expect(res.items[1].isFull, isFalse);
      expect(res.remainder, Decimal.zero);
    });

    test('load receipt_create.json and open_orders.json fixtures and verify parsing', () async {
      final receiptJsonStr = await File('test/fixtures/receipt_create.json').readAsString();
      final receiptMap = jsonDecode(receiptJsonStr) as Map<String, dynamic>;
      final receiptData = receiptMap['data'] as Map<String, dynamic>;
      final receiptResult = ReceiptResult.fromJson(receiptData);

      expect(receiptResult.receipt.receiptNo, 'RC-000008');
      expect(receiptResult.allocations.length, 2);
      expect(receiptResult.allocations[0].orderId, 41);
      expect(receiptResult.allocations[0].orderOutstandingAfter, '0.00');
      expect(receiptResult.customerOutstandingAfter, '47500.00');

      final openOrdersJsonStr = await File('test/fixtures/open_orders.json').readAsString();
      final openOrdersMap = jsonDecode(openOrdersJsonStr) as Map<String, dynamic>;
      final openOrdersData = openOrdersMap['data'] as Map<String, dynamic>;
      final openOrdersResult = OpenOrdersResult.fromJson(openOrdersData);

      expect(openOrdersResult.items.length, 2);
      final preview = previewAllocation(openOrdersResult.items, Decimal.parse('142500.00'));
      expect(preview.items[0].applied, Decimal.parse('95000.00'));
      expect(preview.items[1].applied, Decimal.parse('47500.00'));
    });

    test('CollectionRepository.getPayments shifts Dhaka dates by +06:00 to UTC API dates', () async {
      final adapter = FakeCollectionHttpClientAdapter();
      adapter.responseData = {
        'items': [],
        'page': 1,
        'limit': 20,
        'total': 0,
      };
      final dio = Dio()..httpClientAdapter = adapter;
      final apiClient = ApiClient(customDio: dio, readToken: () async => null);
      final repo = CollectionRepository(apiClient: apiClient);

      await repo.getPayments(from: '2026-03-01', to: '2026-03-01');

      // Dhaka midnight on 2026-03-01 is 2026-02-28T18:00Z, and the end of the
      // Dhaka day is 2026-03-01T17:59Z, so the API gets these UTC dates.
      expect(adapter.capturedOptions?.queryParameters['from'], '2026-02-28');
      expect(adapter.capturedOptions?.queryParameters['to'], '2026-03-01');
    });

    test('buildReceiptPayload omits blank reference and note, keeps amount as String', () {
      final p1 = buildReceiptPayload(amount: '142500.00', method: 'cash', reference: '   ', note: '');
      expect(p1, {'amount': '142500.00', 'method': 'cash'});
      expect(p1['amount'], isA<String>());

      final p2 = buildReceiptPayload(amount: '50000.00', method: 'bank', reference: 'REF-1', note: 'First note');
      expect(p2, {'amount': '50000.00', 'method': 'bank', 'reference': 'REF-1', 'note': 'First note'});
    });

    test('ReceivePaymentController handles 409 conflict and 400 errors', () async {
      final repo409 = FakeCollectionRepo(shouldThrow409: true);
      final controller409 = ReceivePaymentController(repository: repo409);
      await controller409.submitReceipt(7, amount: '300.00', method: 'cash');
      expect(controller409.conflictOpenBalance.value, '250.00');

      final repo400 = FakeCollectionRepo(shouldThrow400: true);
      final controller400 = ReceivePaymentController(repository: repo400);
      await controller400.submitReceipt(7, amount: 'invalid', method: 'cash');
      expect(controller400.errorMessage.value, contains('amount: Amount is invalid'));
    });

    test('Role gating for record payments permission', () {
      expect(Permissions.canRecordPayments(AppRole.sales_officer), isTrue);
      expect(Permissions.canRecordPayments(AppRole.manager), isTrue);
      expect(Permissions.canRecordPayments(AppRole.admin), isFalse);
      expect(Permissions.canRecordPayments(AppRole.warehouse_officer), isFalse);
      expect(Permissions.canRecordPayments(AppRole.employee), isFalse);
    });

    testWidgets('ReceivePaymentSheet success path dialog and controller injection test opened from host screen', (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1400));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final completer = Completer<ReceiptResult>();
      final repo = FakeCollectionRepo(completer: completer);
      final controller = ReceivePaymentController(repository: repo);

      int onSuccessCount = 0;

      await tester.pumpWidget(
        GetMaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => Center(
                child: FilledButton(
                  onPressed: () {
                    showReceivePaymentSheet(
                      context,
                      customerId: 7,
                      customerName: 'Acme Corp',
                      initialOutstanding: '100.00',
                      controller: controller,
                      onSuccess: (result) {
                        onSuccessCount++;
                      },
                    );
                  },
                  child: const Text('Open Sheet'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Open sheet
      await tester.tap(find.text('Open Sheet'));
      await tester.pumpAndSettle();

      expect(find.text('Receive Payment (Receipt)'), findsOneWidget);

      // Enter amount
      await tester.enterText(find.byType(TextFormField).first, '100.00');
      await tester.pump();

      // Tap submit button
      await tester.ensureVisible(find.widgetWithText(FilledButton, 'Record Receipt & Allocate'));
      await tester.tap(find.widgetWithText(FilledButton, 'Record Receipt & Allocate'));
      await tester.pumpAndSettle();

      // Confirm dialog pops up
      expect(find.text('Confirm Receipt Allocation'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Confirm & Allocate'));
      await tester.pump();
      await tester.pump();

      // During submit:
      // 1. Close button is disabled (onPressed is null)
      final closeButton = tester.widget<IconButton>(find.byType(IconButton).first);
      expect(closeButton.onPressed, isNull);

      // 2. Tap outside the sheet (barrier tap / tapAt(10, 10)) leaves sheet open
      await tester.tapAt(const Offset(10, 10));
      await tester.pump();
      expect(find.text('Receive Payment (Receipt)'), findsOneWidget);

      // 3. Back gesture / pop leaves sheet open
      final navState = Navigator.of(tester.element(find.byType(ReceivePaymentSheet)));
      await navState.maybePop();
      await tester.pump();
      expect(find.text('Receive Payment (Receipt)'), findsOneWidget);

      // Complete completer
      completer.complete(
        ReceiptResult(
          receipt: Receipt(id: 8, receiptNo: 'RC-000008', customerId: 7, amount: '100.00', method: 'cash', createdAt: ''),
          allocations: [],
          customerOutstandingAfter: '150.00',
        ),
      );
      await tester.pumpAndSettle();

      // After success:
      // - Sheet is gone
      expect(find.text('Receive Payment (Receipt)'), findsNothing);
      // - Success dialog shows
      expect(find.text('Receipt Created Successfully'), findsOneWidget);
      // - onSuccess ran once
      expect(onSuccessCount, 1);
      // - takeException() is null
      expect(tester.takeException(), isNull);
    });

    testWidgets('ReceivePaymentSheet in-flight disabling test', (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1400));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final completer = Completer<ReceiptResult>();
      final repo = FakeCollectionRepo(completer: completer);
      final controller = ReceivePaymentController(repository: repo);

      await tester.pumpWidget(
        GetMaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => Center(
                child: FilledButton(
                  onPressed: () {
                    showReceivePaymentSheet(
                      context,
                      customerId: 7,
                      customerName: 'Acme Corp',
                      initialOutstanding: '100.00',
                      controller: controller,
                    );
                  },
                  child: const Text('Open Sheet'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      await tester.tap(find.text('Open Sheet'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField).first, '100.00');
      await tester.pump();

      await tester.tap(find.widgetWithText(FilledButton, 'Record Receipt & Allocate'));
      await tester.pumpAndSettle();

      expect(find.text('Confirm Receipt Allocation'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Confirm & Allocate'));
      await tester.pump();
      await tester.pump();

      // Assert label is 'Recording Receipt...' and onPressed is null
      final button = tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Recording Receipt...'));
      expect(button.onPressed, isNull);

      completer.complete(
        ReceiptResult(
          receipt: Receipt(id: 8, receiptNo: 'RC-000008', customerId: 7, amount: '100.00', method: 'cash', createdAt: ''),
          allocations: [],
          customerOutstandingAfter: '150.00',
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Receipt Created Successfully'), findsOneWidget);
    });

    testWidgets('ReceivePaymentSheet overflow test under 320dp width', (tester) async {
      addTearDown(tester.view.reset);
      tester.view.devicePixelRatio = 2.625;
      tester.view.physicalSize = const Size(320 * 2.625, 1400 * 2.625);

      final repo = FakeOverflowRepo();
      final controller = ReceivePaymentController(repository: repo);

      await tester.pumpWidget(
        GetMaterialApp(
          home: Scaffold(
            body: ReceivePaymentSheet(
              customerId: 7,
              customerName: 'Acme Corp',
              initialOutstanding: '0.00',
              controller: controller,
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.enterText(find.byType(TextFormField).first, '95000.00');
      await tester.pump();

      await tester.ensureVisible(find.widgetWithText(FilledButton, 'Record Receipt & Allocate'));
      await tester.tap(find.widgetWithText(FilledButton, 'Record Receipt & Allocate'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      expect(find.text('Confirm Receipt Allocation'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Confirm & Allocate'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      expect(find.text('Receipt Created Successfully'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('ReceivePaymentSheet submit button validation cases', (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1400));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final repo = FakeCollectionRepo();
      final controller = ReceivePaymentController(repository: repo);

      await tester.pumpWidget(
        GetMaterialApp(
          home: Scaffold(
            body: ReceivePaymentSheet(
              customerId: 7,
              customerName: 'Acme Corp',
              initialOutstanding: '0.00',
              controller: controller,
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      FilledButton getSubmitButton() => tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Record Receipt & Allocate'));

      // Case 1: empty
      expect(getSubmitButton().onPressed, isNull);

      // Case 2: "0"
      await tester.enterText(find.byType(TextFormField).first, '0');
      await tester.pump();
      expect(getSubmitButton().onPressed, isNull);

      // Case 3: "-5"
      await tester.enterText(find.byType(TextFormField).first, '-5');
      await tester.pump();
      expect(getSubmitButton().onPressed, isNull);

      // Case 4: "1.234"
      await tester.enterText(find.byType(TextFormField).first, '1.234');
      await tester.pump();
      expect(getSubmitButton().onPressed, isNull);

      // Case 5: "100.00" (valid, balance 250.00)
      await tester.enterText(find.byType(TextFormField).first, '100.00');
      await tester.pump();
      expect(getSubmitButton().onPressed, isNotNull);

      // Case 6: "250.01" (above balance)
      await tester.enterText(find.byType(TextFormField).first, '250.01');
      await tester.pump();
      expect(getSubmitButton().onPressed, isNull);

      // Case 7: "250.00" (equal, valid)
      await tester.enterText(find.byType(TextFormField).first, '250.00');
      await tester.pump();
      expect(getSubmitButton().onPressed, isNotNull);
    });

    testWidgets('ReceivePaymentSheet 400 error handling widget test', (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1400));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final repo = FakeCollectionRepo(shouldThrow400: true);
      final controller = ReceivePaymentController(repository: repo);

      await tester.pumpWidget(
        GetMaterialApp(
          home: Scaffold(
            body: ReceivePaymentSheet(
              customerId: 7,
              customerName: 'Acme Corp',
              initialOutstanding: '0.00',
              controller: controller,
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField).first, '100.00');
      await tester.pump();

      await tester.ensureVisible(find.widgetWithText(FilledButton, 'Record Receipt & Allocate'));
      await tester.tap(find.widgetWithText(FilledButton, 'Record Receipt & Allocate'));
      await tester.pumpAndSettle();

      expect(find.text('Confirm Receipt Allocation'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Confirm & Allocate'));
      await tester.pumpAndSettle();

      // Assert error text 'amount: Amount is invalid' is on screen inside sheet
      expect(find.text('amount: Amount is invalid'), findsOneWidget);
      // Sheet is still open
      expect(find.text('Receive Payment (Receipt)'), findsOneWidget);
      // Entered amount field still holds entered value
      expect(tester.widget<TextFormField>(find.byType(TextFormField).first).controller!.text, '100.00');
    });

    testWidgets('RecordPaymentSheet single-order payment blocks close/back while submitting', (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1400));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final completer = Completer<Payment>();
      final mockRepo = MockOrderRepoForRecord(completer: completer);

      await tester.pumpWidget(
        GetMaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => Center(
                child: FilledButton(
                  onPressed: () {
                    showModalBottomSheet<void>(
                      context: context,
                      isScrollControlled: true,
                      isDismissible: false,
                      enableDrag: false,
                      builder: (context) => RecordPaymentSheet(
                        orderId: 10,
                        orderNo: 'SO-100',
                        outstandingAmount: '500.00',
                        orderRepository: mockRepo,
                      ),
                    );
                  },
                  child: const Text('Open Record Payment'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      await tester.tap(find.text('Open Record Payment'));
      await tester.pumpAndSettle();

      expect(find.byType(RecordPaymentSheet), findsOneWidget);

      await tester.enterText(find.byType(TextFormField).first, '500.00');
      await tester.pump();

      await tester.tap(find.widgetWithText(FilledButton, 'Record Payment'));
      await tester.pump();
      await tester.pump();

      // Assert close button is disabled
      final closeButton = tester.widget<IconButton>(find.byType(IconButton).first);
      expect(closeButton.onPressed, isNull);

      // Assert tapping outside the sheet is blocked
      await tester.tapAt(const Offset(10, 10));
      await tester.pump();
      expect(find.byType(RecordPaymentSheet), findsOneWidget);

      // Assert back is blocked
      final navState = Navigator.of(tester.element(find.byType(RecordPaymentSheet)));
      await navState.maybePop();
      await tester.pump();
      expect(find.byType(RecordPaymentSheet), findsOneWidget);

      // Complete
      completer.complete(const Payment(id: 1, orderId: 10, customerId: 1, amount: '500.00', method: 'cash', outstandingAmount: '0.00'));
      await tester.pumpAndSettle();

      expect(find.byType(RecordPaymentSheet), findsNothing);

      // Let the success snackbar's duration elapse so no timer remains pending.
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
    });
  });
}
