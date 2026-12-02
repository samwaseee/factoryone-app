// ignore_for_file: overridden_fields, deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:factoryone/core/constants/app_roles.dart';
import 'package:factoryone/core/theme/app_theme.dart';
import 'package:factoryone/features/auth/controllers/auth_controller.dart';
import 'package:factoryone/features/auth/models/user.dart';
import 'package:factoryone/features/dashboard/controllers/dashboard_controller.dart';
import 'package:factoryone/features/dashboard/models/dashboard_summary.dart';
import 'package:factoryone/features/dashboard/views/dashboard_view.dart';
import 'package:factoryone/features/notifications/controllers/notification_controller.dart';

class _FakeAuthController extends GetxController implements AuthController {
  @override
  final Rxn<User> currentUser = Rxn<User>(const User(
    id: '1',
    name: 'Sales User',
    email: 'sales@factoryone.com',
    role: AppRole.sales_officer,
  ));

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

class _FakeDashboardController extends DashboardController {
  @override
  final Rxn<DashboardSummary> summary = Rxn<DashboardSummary>();

  @override
  final RxBool isLoadingSummary = false.obs;

  @override
  NotificationController get notificationController => _FakeNotificationController();

  @override
  AuthController get authController => Get.find<AuthController>();
}

void main() {
  setUp(() {
    Get.reset();
  });

  group('KPI Card Polish Tests', () {
    testWidgets('Singular and plural subtitles for orders and customers are displayed correctly', (tester) async {
      Get.put<AuthController>(_FakeAuthController());
      final controller = _FakeDashboardController();
      controller.summary.value = const DashboardSummary(
        sales: DashboardSales(
          todayTotal: '1000.00',
          monthTotal: '2000.00',
          todayOrders: 1, // singular "1 order"
          monthOrders: 5, // plural "5 orders"
        ),
        collections: DashboardCollections(
          todayTotal: '500.00',
          monthTotal: '1500.00',
        ),
        receivables: DashboardReceivables(
          totalOutstanding: '300.00',
          customersWithDues: 1, // singular "1 customer"
        ),
      );
      Get.put<DashboardController>(controller);

      await tester.pumpWidget(
        const GetMaterialApp(
          home: DashboardView(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text("Today's Sales"), findsOneWidget);
      expect(find.text('1 order'), findsOneWidget);

      expect(find.text('This Month'), findsOneWidget);
      expect(find.text('5 orders'), findsOneWidget);

      expect(find.text('Collected Today'), findsOneWidget);

      expect(find.text('Total Outstanding'), findsOneWidget);
      expect(find.text('1 customer'), findsOneWidget);
    });

    testWidgets('Zero amounts use muted text color (AppTheme.textSecondary)', (tester) async {
      Get.put<AuthController>(_FakeAuthController());
      final controller = _FakeDashboardController();
      controller.summary.value = const DashboardSummary(
        sales: DashboardSales(
          todayTotal: '0.00', // zero amount
          monthTotal: '1500.00', // non-zero amount
          todayOrders: 0,
          monthOrders: 3,
        ),
        collections: DashboardCollections(
          todayTotal: '0.00',
          monthTotal: '0.00',
        ),
        receivables: DashboardReceivables(
          totalOutstanding: '0.00',
          customersWithDues: 0,
        ),
      );
      Get.put<DashboardController>(controller);

      await tester.pumpWidget(
        const GetMaterialApp(
          home: DashboardView(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('0 orders'), findsOneWidget);
      expect(find.text('0 customers'), findsOneWidget);

      // Verify zero amount MoneyText uses AppTheme.textSecondary color
      final Text todayAmountWidget = tester.widget(find.text('৳ 0.00').first);
      expect(todayAmountWidget.style?.color, equals(AppTheme.textSecondary));

      // Verify non-zero amount MoneyText uses its accent color
      final Text monthAmountWidget = tester.widget(find.text('৳ 1,500.00'));
      expect(monthAmountWidget.style?.color, equals(const Color(0xFF4F46E5)));
    });

    testWidgets('No title wraps or overflows at a 360dp-wide screen with 1.3x text scaling', (tester) async {
      tester.view.physicalSize = const Size(360 * 2.0, 800 * 2.0);
      tester.view.devicePixelRatio = 2.0;

      Get.put<AuthController>(_FakeAuthController());
      final controller = _FakeDashboardController();
      controller.summary.value = const DashboardSummary(
        sales: DashboardSales(
          todayTotal: '1234567.89',
          monthTotal: '98765432.10',
          todayOrders: 12,
          monthOrders: 345,
        ),
        collections: DashboardCollections(
          todayTotal: '456789.00',
          monthTotal: '8888888.00',
        ),
        receivables: DashboardReceivables(
          totalOutstanding: '9999999.99',
          customersWithDues: 18,
        ),
      );
      Get.put<DashboardController>(controller);

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(360, 800),
            textScaler: TextScaler.linear(1.3),
          ),
          child: const GetMaterialApp(
            home: DashboardView(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text("Today's Sales"), findsOneWidget);
      expect(find.text('This Month'), findsOneWidget);
      expect(find.text('Collected Today'), findsOneWidget);
      expect(find.text('Total Outstanding'), findsOneWidget);

      // Reset test view dimensions
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  });
}
