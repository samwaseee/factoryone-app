import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:factoryone/core/api/api_client.dart';
import 'package:factoryone/core/constants/app_roles.dart';
import 'package:factoryone/features/auth/controllers/auth_controller.dart';
import 'package:factoryone/features/auth/models/user.dart';
import 'package:factoryone/features/orders/models/sales_order.dart';
import 'package:factoryone/features/orders/repositories/order_repository.dart';
import 'package:factoryone/features/orders/controllers/order_list_controller.dart';
import 'package:factoryone/features/orders/views/order_list_view.dart';

class _FakeAuthController extends GetxController implements AuthController {
  @override
  final Rxn<User> currentUser = Rxn<User>(const User(
    id: '1',
    name: 'Admin',
    email: 'admin@factoryone.com',
    role: AppRole.admin,
  ));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeGetOrdersAdapter implements HttpClientAdapter {
  Map<String, dynamic>? lastQueryParameters;
  int callCount = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    callCount++;
    lastQueryParameters = options.queryParameters;

    final responseBody = jsonEncode({
      'success': true,
      'data': {
        'items': [
          {
            'id': 1,
            'order_no': 'SO-001',
            'customer_id': 1,
            'warehouse_id': 1,
            'status': 'confirmed',
            'total_amount': '1000.00',
            'paid_amount': '400.00',
            'outstanding_amount': '600.00',
            'created_by': 1,
            'created_at': '2026-03-01T00:00:00Z',
          }
        ],
        'page': 1,
        'limit': 20,
        'total': 1,
      }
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

class _StaleResponseTestAdapter implements HttpClientAdapter {
  int callCount = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    callCount++;
    final currentCall = callCount;

    if (currentCall == 1) {
      // First request takes longer to respond
      await Future.delayed(const Duration(milliseconds: 150));
      final responseBody = jsonEncode({
        'success': true,
        'data': {
          'items': [
            {
              'id': 101,
              'order_no': 'SO-STALE-OLD',
              'customer_id': 1,
              'warehouse_id': 1,
              'status': 'confirmed',
              'total_amount': '100.00',
              'created_by': 1,
              'created_at': '2026-03-01T00:00:00Z',
            }
          ],
          'page': 1,
          'limit': 20,
          'total': 1,
        }
      });
      return ResponseBody.fromString(responseBody, 200, headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      });
    } else {
      // Second request responds immediately
      final responseBody = jsonEncode({
        'success': true,
        'data': {
          'items': [
            {
              'id': 202,
              'order_no': 'SO-FRESH-NEW',
              'customer_id': 1,
              'warehouse_id': 1,
              'status': 'confirmed',
              'total_amount': '200.00',
              'created_by': 1,
              'created_at': '2026-03-01T00:00:00Z',
            }
          ],
          'page': 1,
          'limit': 20,
          'total': 1,
        }
      });
      return ResponseBody.fromString(responseBody, 200, headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      });
    }
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  group('Order UX Step 3 Tests', () {
    test('OrderRepository.getOrders sends search and payment=unpaid parameters', () async {
      final adapter = _FakeGetOrdersAdapter();
      final dio = Dio()..httpClientAdapter = adapter;
      final apiClient = ApiClient(customDio: dio, readToken: () async => null);
      final repo = OrderRepository(apiClient: apiClient);

      await repo.getOrders(search: 'SO-001', unpaid: true);

      expect(adapter.lastQueryParameters, isNotNull);
      expect(adapter.lastQueryParameters!['search'], 'SO-001');
      expect(adapter.lastQueryParameters!['payment'], 'unpaid');
    });

    test('OrderListController ignores stale responses when older request finishes after newer request', () async {
      final adapter = _StaleResponseTestAdapter();
      final dio = Dio()..httpClientAdapter = adapter;
      final apiClient = ApiClient(customDio: dio, readToken: () async => null);
      final repo = OrderRepository(apiClient: apiClient);

      final controller = OrderListController(repository: repo);

      // Trigger first request (which takes 150ms)
      final future1 = controller.fetchOrders(refresh: true);
      // Trigger second request immediately after (which finishes in 0ms)
      final future2 = controller.fetchOrders(refresh: true);

      await Future.wait([future1, future2]);

      // Verify that orders list contains the fresh data and NOT the stale old data from request 1
      expect(controller.orders.length, 1);
      expect(controller.orders.first.orderNo, 'SO-FRESH-NEW');
      expect(controller.orders.any((o) => o.orderNo == 'SO-STALE-OLD'), isFalse);
    });

    testWidgets('Order row display per status (confirmed shows total/paid/outstanding, draft/cancelled show only total)', (tester) async {
      Get.put<AuthController>(_FakeAuthController());

      final confirmedOrder = SalesOrder(
        id: 1,
        orderNo: 'SO-CONF',
        customerId: 1,
        warehouseId: 1,
        status: 'confirmed',
        totalAmount: '1000.00',
        paidAmount: '400.00',
        outstandingAmount: '600.00',
        createdBy: 1,
        createdAt: '2026-03-01T00:00:00Z',
      );

      final draftOrder = SalesOrder(
        id: 2,
        orderNo: 'SO-DFT',
        customerId: 1,
        warehouseId: 1,
        status: 'draft',
        totalAmount: '500.00',
        createdBy: 1,
        createdAt: '2026-03-01T00:00:00Z',
      );

      final controller = OrderListController();
      controller.orders.value = [confirmedOrder, draftOrder];
      Get.put<OrderListController>(controller);

      await tester.pumpWidget(
        const GetMaterialApp(
          home: OrderListView(),
        ),
      );
      await tester.pumpAndSettle();

      // Confirmed order should show Total, Paid, Outstanding
      expect(find.text('Total: ৳ 1,000.00'), findsOneWidget);
      expect(find.text('Paid: ৳ 400.00'), findsOneWidget);
      expect(find.text('Outstanding: ৳ 600.00'), findsOneWidget);

      // Draft order should show only Total (not Paid or Outstanding)
      expect(find.text('Total: ৳ 500.00'), findsOneWidget);
      expect(find.text('Paid: ৳ 0.00'), findsNothing);
    });
  });
}
