// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:factoryone/core/constants/app_roles.dart';
import 'package:factoryone/features/auth/controllers/auth_controller.dart';
import 'package:factoryone/features/auth/models/user.dart';
import 'package:factoryone/features/collections/controllers/collections_controller.dart';
import 'package:factoryone/features/customers/controllers/customer_list_controller.dart';
import 'package:factoryone/features/customers/models/customer.dart';
import 'package:factoryone/features/customers/repositories/customer_repository.dart';
import 'package:factoryone/features/customers/views/customer_list_view.dart';
import 'package:factoryone/features/orders/controllers/order_list_controller.dart';

class _FakeCustomerRepository extends CustomerRepository {
  @override
  Future<CustomerPaginatedResponse> getCustomers({
    int page = 1,
    int limit = 20,
    String? search,
    bool hasDues = false,
    String sort = 'name',
  }) async {
    return const CustomerPaginatedResponse(items: [], page: 1, limit: 20, total: 0);
  }
}

void main() {
  setUp(() {
    Get.reset();
  });

  group('Session Clearance & Filter Chip UX Tests', () {
    test('CustomerListController filters and items reset on logout', () async {
      final authController = AuthController();
      Get.put<AuthController>(authController);

      final custController = CustomerListController(repository: _FakeCustomerRepository());
      Get.put<CustomerListController>(custController);

      // Set non-default filters and mock data
      custController.hasDuesOnly.value = true;
      custController.sortBy.value = 'dues';
      custController.searchQuery.value = 'Acme';
      custController.customers.value = [
        const Customer(id: 1, name: 'User 1 Customer', creditLimit: '100.00'),
      ];

      expect(custController.hasDuesOnly.value, isTrue);
      expect(custController.sortBy.value, 'dues');
      expect(custController.customers.length, 1);

      // Log out
      authController.clearUserSessionData();

      // Verify controller was removed from GetX container
      expect(Get.isRegistered<CustomerListController>(), isFalse);

      // Log in as a different user & instantiate fresh controller
      authController.currentUser.value = const User(
        id: '2',
        name: 'User 2',
        email: 'user2@example.com',
        role: AppRole.sales_officer,
      );

      final newCustController = CustomerListController(repository: _FakeCustomerRepository());
      Get.put<CustomerListController>(newCustController);

      // Verify filters are back to defaults and list does not contain previous user's items
      expect(newCustController.hasDuesOnly.value, isFalse);
      expect(newCustController.sortBy.value, 'name');
      expect(newCustController.searchQuery.value, '');
      expect(newCustController.customers.any((c) => c.name == 'User 1 Customer'), isFalse);
    });

    test('OrderListController and CollectionsController filters reset on logout', () async {
      final authController = AuthController();
      Get.put<AuthController>(authController);

      final orderController = OrderListController();
      Get.put<OrderListController>(orderController);

      final collectionController = CollectionsController();
      Get.put<CollectionsController>(collectionController);

      // Set non-default filters
      orderController.selectedStatus.value = 'confirmed';
      orderController.isUnpaid.value = true;
      orderController.searchQuery.value = 'SO-001';

      collectionController.filterCustomerId.value = 99;
      collectionController.filterFrom.value = '2026-01-01';

      // Log out & clear session data
      authController.clearUserSessionData();

      expect(Get.isRegistered<OrderListController>(), isFalse);
      expect(Get.isRegistered<CollectionsController>(), isFalse);

      // Re-instantiate controllers for new session
      final newOrderController = OrderListController();
      final newCollectionController = CollectionsController();

      expect(newOrderController.selectedStatus.value, 'all');
      expect(newOrderController.isUnpaid.value, isFalse);
      expect(newOrderController.searchQuery.value, '');

      expect(newCollectionController.filterCustomerId.value, isNull);
      expect(newCollectionController.filterFrom.value, isNull);
      expect(newCollectionController.hasActiveFilters, isFalse);
    });

    testWidgets('Filter chip width does not change between selected and unselected state (no checkmark layout shift)', (tester) async {
      final authController = AuthController();
      authController.currentUser.value = const User(
        id: '1',
        name: 'Sales',
        email: 'sales@example.com',
        role: AppRole.sales_officer,
      );
      Get.put<AuthController>(authController);

      final custController = CustomerListController(repository: _FakeCustomerRepository());
      Get.put<CustomerListController>(custController);

      await tester.pumpWidget(
        const GetMaterialApp(home: CustomerListView()),
      );
      await tester.pumpAndSettle();

      final chipFinder = find.byKey(const Key('customers-has-dues-filter'));
      final Size sizeUnselected = tester.getSize(chipFinder);

      // Tap to select chip
      await tester.tap(chipFinder);
      await tester.pumpAndSettle();

      final Size sizeSelected = tester.getSize(chipFinder);

      // Verify widths are identical (no layout shift from checkmark)
      expect(sizeSelected.width, equals(sizeUnselected.width));
    });

    testWidgets('CustomerListView renders without overflow at 320dp width and 1.3x text scaling', (tester) async {
      final authController = AuthController();
      authController.currentUser.value = const User(
        id: '1',
        name: 'Sales',
        email: 'sales@example.com',
        role: AppRole.sales_officer,
      );
      Get.put<AuthController>(authController);

      final custController = CustomerListController(repository: _FakeCustomerRepository());
      Get.put<CustomerListController>(custController);

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(320, 800),
            textScaler: TextScaler.linear(1.3),
          ),
          child: const GetMaterialApp(home: CustomerListView()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Customers'), findsOneWidget);
      expect(find.text('Has dues'), findsOneWidget);
      expect(find.text('Sort:'), findsOneWidget);
      expect(find.text('Name'), findsOneWidget);
      expect(find.text('Highest due'), findsOneWidget);
    });
  });
}
