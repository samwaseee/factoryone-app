// ignore_for_file: overridden_fields, deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:factoryone/core/constants/app_roles.dart';
import 'package:factoryone/features/auth/controllers/auth_controller.dart';
import 'package:factoryone/features/auth/models/user.dart';
import 'package:factoryone/features/dashboard/controllers/dashboard_controller.dart';
import 'package:factoryone/features/dashboard/models/admin_overview.dart';
import 'package:factoryone/features/dashboard/models/dashboard_summary.dart';
import 'package:factoryone/features/dashboard/repositories/dashboard_repository.dart';
import 'package:factoryone/features/dashboard/views/dashboard_view.dart';
import 'package:factoryone/features/notifications/controllers/notification_controller.dart';
import 'package:factoryone/features/stock/controllers/stock_controller.dart';
import 'package:factoryone/features/stock/models/stock_item.dart';
import 'package:factoryone/features/stock/models/warehouse.dart';
import 'package:factoryone/features/stock/views/stock_view.dart';

class _FakeAuthController extends GetxController implements AuthController {
  _FakeAuthController(this.role);

  final AppRole role;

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
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeNotificationController extends GetxController implements NotificationController {
  @override
  final RxInt unreadCount = 0.obs;

  @override
  Future<void> fetchUnreadCount() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeDashboardRepo extends DashboardRepository {
  @override
  Future<AdminOverview> getAdminOverview() async {
    return const AdminOverview(
      users: AdminUsersOverview(active: 10, pending: 0, rejected: 0, disabled: 0, activeByRole: {'sales_officer': 10}),
      pendingPreview: [],
      activityToday: AdminActivityToday(logins: 0, failedLogins: 0, signups: 0, ordersCreated: 0, paymentsRecorded: 0, stockMovements: 0),
      failedLogins24h: 0,
      recentAudit: [],
    );
  }
}

class _FakeDashboardController extends DashboardController {
  _FakeDashboardController({required this.role}) : super(repository: _FakeDashboardRepo());

  final AppRole role;

  @override
  final Rxn<DashboardSummary> summary = Rxn<DashboardSummary>();

  @override
  final RxBool isLoadingSummary = false.obs;

  @override
  NotificationController get notificationController => _FakeNotificationController();

  @override
  AuthController get authController => Get.find<AuthController>();

  @override
  AppRole get currentRole => role;
}

class _FakeStockController extends GetxController implements StockController {
  @override
  final RxList<StockItem> stockItems = <StockItem>[].obs;

  @override
  final RxList<Warehouse> warehouses = <Warehouse>[].obs;

  @override
  final Rxn<Warehouse> selectedWarehouse = Rxn<Warehouse>();

  @override
  final RxBool isLoading = false.obs;

  @override
  final RxBool isMoreLoading = false.obs;

  @override
  final RxBool hasMore = false.obs;

  @override
  final RxnString errorMessage = RxnString();

  @override
  Future<void> refreshList() async {}

  @override
  Future<void> loadNextPage() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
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
);

void main() {
  setUp(() {
    Get.reset();
  });

  group('Admin Read-Only UI Permissions Widget Tests', () {
    testWidgets('Admin does not see New order / Receive payment quick actions on Dashboard', (tester) async {
      Get.put<AuthController>(_FakeAuthController(AppRole.admin));
      final controller = _FakeDashboardController(role: AppRole.admin);
      controller.summary.value = _summary;
      Get.put<DashboardController>(controller);

      await tester.pumpWidget(
        const GetMaterialApp(home: DashboardView()),
      );
      await tester.pumpAndSettle();

      expect(find.text('Quick actions'), findsNothing);
      expect(find.text('New order'), findsNothing);
      expect(find.text('Receive payment'), findsNothing);
    });

    testWidgets('sales_officer and manager see New order and Receive payment quick actions on Dashboard', (tester) async {
      // 1. Sales Officer
      Get.put<AuthController>(_FakeAuthController(AppRole.sales_officer));
      final salesController = _FakeDashboardController(role: AppRole.sales_officer);
      salesController.summary.value = _summary;
      Get.put<DashboardController>(salesController);

      await tester.pumpWidget(
        const GetMaterialApp(home: DashboardView()),
      );
      await tester.pumpAndSettle();

      expect(find.text('Quick actions'), findsOneWidget);
      expect(find.text('New order'), findsOneWidget);
      expect(find.text('Receive payment'), findsOneWidget);

      Get.reset();

      // 2. Manager
      Get.put<AuthController>(_FakeAuthController(AppRole.manager));
      final mgrController = _FakeDashboardController(role: AppRole.manager);
      mgrController.summary.value = _summary;
      Get.put<DashboardController>(mgrController);

      await tester.pumpWidget(
        const GetMaterialApp(home: DashboardView()),
      );
      await tester.pumpAndSettle();

      expect(find.text('Quick actions'), findsOneWidget);
      expect(find.text('New order'), findsOneWidget);
      expect(find.text('Receive payment'), findsOneWidget);
    });

    testWidgets('warehouse_officer sees stock actions ("Receive Stock", "Adjust stock") and admin does not', (tester) async {
      // 1. Warehouse Officer sees stock actions
      Get.put<AuthController>(_FakeAuthController(AppRole.warehouse_officer));
      final stockController1 = _FakeStockController();
      Get.put<StockController>(stockController1);

      await tester.pumpWidget(
        const GetMaterialApp(home: StockView()),
      );
      await tester.pumpAndSettle();

      expect(find.text('Receive Stock'), findsOneWidget);
      expect(find.byKey(const Key('adjust_stock_action')), findsOneWidget);

      Get.reset();

      // 2. Admin does NOT see stock actions
      Get.put<AuthController>(_FakeAuthController(AppRole.admin));
      final stockController2 = _FakeStockController();
      Get.put<StockController>(stockController2);

      await tester.pumpWidget(
        const GetMaterialApp(home: StockView()),
      );
      await tester.pumpAndSettle();

      expect(find.text('Receive Stock'), findsNothing);
      expect(find.byKey(const Key('adjust_stock_action')), findsNothing);
    });
  });
}
