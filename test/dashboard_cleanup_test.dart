// ignore_for_file: deprecated_member_use, annotate_overrides, overridden_fields, unused_import
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'package:factoryone/app_routes.dart';
import 'package:factoryone/core/constants/app_roles.dart';
import 'package:factoryone/core/constants/permissions.dart';
import 'package:factoryone/core/constants/role_modules.dart';
import 'package:factoryone/core/widgets/widgets.dart';
import 'package:factoryone/features/auth/controllers/auth_controller.dart';
import 'package:factoryone/features/auth/models/user.dart';
import 'package:factoryone/features/dashboard/controllers/dashboard_controller.dart';
import 'package:factoryone/features/dashboard/models/dashboard_summary.dart';
import 'package:factoryone/features/dashboard/views/dashboard_view.dart';
import 'package:factoryone/features/notifications/controllers/notification_controller.dart';
import 'package:factoryone/features/orders/models/sales_order.dart';

class FakeAuthController extends GetxController implements AuthController {
  FakeAuthController(this.role);

  final AppRole role;
  int logoutCount = 0;

  @override
  final Rxn<User> currentUser = Rxn<User>();

  @override
  void onInit() {
    super.onInit();
    currentUser.value = User(
      id: '1',
      name: 'Test User',
      email: 'test@example.com',
      role: role,
    );
  }

  @override
  Future<void> logout() async {
    logoutCount++;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeNotificationController extends GetxController
    implements NotificationController {
  @override
  final RxInt unreadCount = 0.obs;

  @override
  Future<void> fetchUnreadCount() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeDashboardController extends DashboardController {
  FakeDashboardController({required this.role});

  final AppRole role;
  int refreshCount = 0;
  int fetchCount = 0;
  ModuleItem? lastOpenedModule;

  @override
  final Rxn<DashboardSummary> summary = Rxn<DashboardSummary>();
  @override
  final RxBool isLoadingSummary = false.obs;
  @override
  final RxnString summaryError = RxnString();
  @override
  final RxInt pendingApprovalsCount = 0.obs;

  @override
  NotificationController get notificationController => FakeNotificationController();

  @override
  AuthController get authController => Get.find<AuthController>();
  @override
  User? get currentUser => authController.currentUser.value;
  @override
  AppRole get currentRole => role;
  @override
  List<ModuleItem> get accessibleModules => roleModules[role] ?? const [];
  @override
  bool get canViewCustomers =>
      accessibleModules.any((m) => m.key == 'customers');

  @override
  Future<void> openCustomersWithDues() async {
    await Get.toNamed<void>(
      AppRoutes.customers,
      arguments: {'hasDues': true, 'sort': 'dues'},
    );
  }

  @override
  Future<void> fetchDashboardSummary() async {
    fetchCount++;
  }

  @override
  Future<void> refreshDashboard() async {
    refreshCount++;
  }

  @override
  void openModule(ModuleItem module) {
    lastOpenedModule = module;
  }

  @override
  Future<void> openNotifications() async {}
}

class _CustomersArgsProbe extends StatelessWidget {
  const _CustomersArgsProbe();

  @override
  Widget build(BuildContext context) {
    final args = Get.arguments as Map?;
    return Scaffold(
      body: Text(
        'customers hasDues=${args?['hasDues']} sort=${args?['sort']}',
      ),
    );
  }
}

class _CreateOrderProbe extends StatelessWidget {
  const _CreateOrderProbe(this.order);

  final SalesOrder order;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: ElevatedButton(
          onPressed: () => Get.back<SalesOrder>(result: order),
          child: const Text('Finish order'),
        ),
      ),
    );
  }
}

final _summary = DashboardSummary(
  asOf: '2026-03-01T00:00:00Z',
  sales: const DashboardSales(
    todayTotal: '50000.00',
    monthTotal: '1500000.00',
    todayOrders: 3,
    monthOrders: 45,
  ),
  collections: const DashboardCollections(
    todayTotal: '45000.00',
    monthTotal: '1400000.00',
  ),
  receivables: const DashboardReceivables(
    totalOutstanding: '2600000.00',
    customersWithDues: 1,
  ),
  inventory: const DashboardInventory(
    lowStockCount: 1,
    lowStockItems: [
      DashboardLowStockItem(
        warehouseId: 1,
        warehouseName: 'Main Warehouse',
        productId: 1,
        sku: 'TMT-12',
        productName: 'TMT Bar 12mm',
        quantity: '5.000',
        reorderLevel: '10.000',
        unit: 'tonne',
      ),
    ],
  ),
  transfers: const DashboardTransfers(pendingCount: 2),
);

void main() {
  setUp(() {
    Get.reset();
  });

  group('Dashboard cleanup and refactor tests', () {
    testWidgets('sales officer sees only allowed modules and quick actions', (
      tester,
    ) async {
      Get.put<AuthController>(FakeAuthController(AppRole.sales_officer));
      final controller = FakeDashboardController(role: AppRole.sales_officer);
      controller.summary.value = _summary;
      Get.put<DashboardController>(controller);

      await tester.pumpWidget(
        const GetMaterialApp(home: DashboardView()),
      );
      await tester.pumpAndSettle();

      expect(find.text('Quick actions'), findsOneWidget);
      expect(find.text('New order'), findsOneWidget);
      expect(find.text('Receive payment'), findsOneWidget);

      expect(find.text('Customers'), findsOneWidget);
      expect(find.text('Sales Orders'), findsOneWidget);
      expect(find.text('Collections'), findsOneWidget);
      expect(find.text('Stock Availability'), findsOneWidget);

      expect(find.text('Stock Balances'), findsNothing);
      expect(find.text('Products'), findsNothing);
      expect(find.text('Stock Transfers'), findsNothing);
      expect(find.text('Approvals'), findsNothing);
    });

    testWidgets('warehouse officer sees correct modules and no sales quick actions', (
      tester,
    ) async {
      Get.put<AuthController>(FakeAuthController(AppRole.warehouse_officer));
      final controller = FakeDashboardController(role: AppRole.warehouse_officer);
      controller.summary.value = _summary;
      Get.put<DashboardController>(controller);

      await tester.pumpWidget(
        const GetMaterialApp(home: DashboardView()),
      );
      await tester.pumpAndSettle();

      expect(find.text('Quick actions'), findsNothing);
      expect(find.text('Stock Balances'), findsOneWidget);
      expect(find.text('Products'), findsOneWidget);
      expect(find.text('Stock Transfers'), findsOneWidget);
      expect(find.text('Customers'), findsNothing);
      expect(find.text('Sales Orders'), findsNothing);
    });

    testWidgets('tap on low stock item navigates to stock view', (
      tester,
    ) async {
      Get.put<AuthController>(FakeAuthController(AppRole.sales_officer));
      final controller = FakeDashboardController(role: AppRole.sales_officer);
      controller.summary.value = _summary;
      Get.put<DashboardController>(controller);

      await tester.pumpWidget(
        GetMaterialApp(
          initialRoute: '/',
          getPages: [
            GetPage(name: '/', page: () => const DashboardView()),
            GetPage(name: AppRoutes.stock, page: () => const Scaffold(body: Text('Stock Screen'))),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('TMT Bar 12mm'), findsOneWidget);
      await tester.ensureVisible(find.text('TMT Bar 12mm'));
      await tester.tap(find.text('TMT Bar 12mm'));
      await tester.pumpAndSettle();

      expect(find.text('Stock Screen'), findsOneWidget);
    });

    testWidgets('tap on pending transfers banner navigates to transfers view', (
      tester,
    ) async {
      Get.put<AuthController>(FakeAuthController(AppRole.manager));
      final controller = FakeDashboardController(role: AppRole.manager);
      controller.summary.value = _summary;
      Get.put<DashboardController>(controller);

      await tester.pumpWidget(
        GetMaterialApp(
          initialRoute: '/',
          getPages: [
            GetPage(name: '/', page: () => const DashboardView()),
            GetPage(name: AppRoutes.transfers, page: () => const Scaffold(body: Text('Transfers Screen'))),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Pending Stock Transfers'), findsOneWidget);
      await tester.tap(find.text('Pending Stock Transfers'));
      await tester.pumpAndSettle();

      expect(find.text('Transfers Screen'), findsOneWidget);
    });

    testWidgets('tap on Total Outstanding KPI card navigates to customers with dues', (
      tester,
    ) async {
      Get.put<AuthController>(FakeAuthController(AppRole.sales_officer));
      final controller = FakeDashboardController(role: AppRole.sales_officer);
      controller.summary.value = _summary;
      Get.put<DashboardController>(controller);

      await tester.pumpWidget(
        GetMaterialApp(
          initialRoute: '/',
          getPages: [
            GetPage(name: '/', page: () => const DashboardView()),
            GetPage(name: AppRoutes.customers, page: () => const _CustomersArgsProbe()),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Total Outstanding'), findsOneWidget);
      await tester.tap(find.text('Total Outstanding'));
      await tester.pumpAndSettle();

      expect(find.text('customers hasDues=true sort=dues'), findsOneWidget);
    });

    testWidgets('Quick action New order opens create order flow and refreshes dashboard on return', (
      tester,
    ) async {
      Get.put<AuthController>(FakeAuthController(AppRole.sales_officer));
      final controller = FakeDashboardController(role: AppRole.sales_officer);
      controller.summary.value = _summary;
      Get.put<DashboardController>(controller);

      const fakeCreatedOrder = SalesOrder(
        id: 99,
        orderNo: 'SO-999',
        customerId: 1,
        warehouseId: 1,
        status: 'draft',
        totalAmount: '1000.00',
        createdBy: 1,
        createdAt: '2026-03-01T00:00:00Z',
      );

      await tester.pumpWidget(
        GetMaterialApp(
          initialRoute: '/',
          getPages: [
            GetPage(
              name: '/',
              page: () => DashboardView(
                createOrderBuilder: () => const _CreateOrderProbe(fakeCreatedOrder),
                orderDetailBuilder: (id) => Scaffold(body: Text('Order Detail #$id')),
              ),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('New order'), findsOneWidget);
      await tester.tap(find.text('New order'));
      await tester.pumpAndSettle();

      expect(find.text('Finish order'), findsOneWidget);
      await tester.tap(find.text('Finish order'));
      await tester.pumpAndSettle();

      expect(controller.refreshCount, 1);
      expect(find.text('Order Detail #99'), findsOneWidget);
    });

    testWidgets('Logout confirmation dialog cancels on cancel and logs out on confirm', (
      tester,
    ) async {
      final auth = FakeAuthController(AppRole.manager);
      Get.put<AuthController>(auth);
      final controller = FakeDashboardController(role: AppRole.manager);
      controller.summary.value = _summary;
      Get.put<DashboardController>(controller);

      await tester.pumpWidget(
        const GetMaterialApp(home: DashboardView()),
      );
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.logout_rounded), findsOneWidget);
      await tester.tap(find.byIcon(Icons.logout_rounded));
      await tester.pumpAndSettle();

      expect(find.text('Logout?'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(find.text('Logout?'), findsNothing);
      expect(auth.logoutCount, 0);

      await tester.tap(find.byIcon(Icons.logout_rounded));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Logout'));
      await tester.pumpAndSettle();

      expect(auth.logoutCount, 1);
    });

    testWidgets('loading, error and empty states are preserved', (tester) async {
      Get.put<AuthController>(FakeAuthController(AppRole.transporter));
      final controller = FakeDashboardController(role: AppRole.transporter);
      controller.isLoadingSummary.value = true;
      Get.put<DashboardController>(controller);

      await tester.pumpWidget(
        const GetMaterialApp(home: DashboardView()),
      );
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.byType(RefreshIndicator), findsOneWidget);
      expect(find.text('No Modules'), findsOneWidget);

      controller.isLoadingSummary.value = false;
      controller.summaryError.value = 'Could not load dashboard';
      await tester.pump();

      expect(find.byType(ErrorState), findsOneWidget);
      expect(find.text('Could not load dashboard'), findsOneWidget);
    });
  });
}
