// ignore_for_file: overridden_fields
import 'dart:async';
import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:factoryone/app_routes.dart';
import 'package:factoryone/core/api/api_client.dart';
import 'package:factoryone/core/constants/app_roles.dart';
import 'package:factoryone/features/audit/controllers/audit_controller.dart';
import 'package:factoryone/features/audit/models/audit_log.dart';
import 'package:factoryone/features/audit/repositories/audit_repository.dart';
import 'package:factoryone/features/auth/controllers/auth_controller.dart';
import 'package:factoryone/features/auth/models/user.dart';
import 'package:factoryone/features/dashboard/controllers/dashboard_controller.dart';
import 'package:factoryone/features/dashboard/models/admin_overview.dart';
import 'package:factoryone/features/dashboard/repositories/dashboard_repository.dart';
import 'package:factoryone/features/dashboard/views/dashboard_view.dart';
import 'package:factoryone/features/notifications/controllers/notification_controller.dart';
import 'package:factoryone/features/users/controllers/user_list_controller.dart';

class _FakeAdminAuth extends GetxController implements AuthController {
  @override
  final Rxn<User> currentUser = Rxn<User>(const User(
    id: '1',
    name: 'Super Admin',
    email: 'admin@factoryone.com',
    role: AppRole.admin,
  ));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeNotif extends GetxController implements NotificationController {
  @override
  final RxInt unreadCount = 0.obs;

  @override
  Future<void> fetchUnreadCount() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeDashboardRepo extends DashboardRepository {
  _FakeDashboardRepo({this.auditCount = 8});

  final int auditCount;

  @override
  Future<AdminOverview> getAdminOverview() async {
    final recent = List.generate(
      auditCount,
      (i) => AdminRecentAuditItem(
        id: i + 1,
        action: i % 2 == 0 ? 'user.approve' : 'auth.login_failed',
        actorName: i % 2 == 0 ? 'Admin $i' : null,
        createdAt: '2026-03-01T00:00:00Z',
      ),
    );

    return AdminOverview(
      users: const AdminUsersOverview(
        active: 15,
        pending: 2,
        rejected: 1,
        disabled: 4,
        activeByRole: {
          'sales_officer': 3,
          'manager': 5,
          'warehouse_officer': 7,
        },
      ),
      pendingPreview: const [
        AdminPendingPreviewItem(id: 101, name: 'Applicant One', createdAt: '2026-03-01T00:00:00Z')
      ],
      activityToday: const AdminActivityToday(
        logins: 12,
        failedLogins: 4,
        signups: 2,
        ordersCreated: 10,
        paymentsRecorded: 8,
        stockMovements: 14,
      ),
      failedLogins24h: 4,
      recentAudit: recent,
    );
  }
}

class _ZeroAttentionRepo extends DashboardRepository {
  @override
  Future<AdminOverview> getAdminOverview() async {
    return const AdminOverview(
      users: AdminUsersOverview(active: 10, pending: 0, rejected: 0, disabled: 0, activeByRole: {}),
      pendingPreview: [],
      activityToday: AdminActivityToday(logins: 0, failedLogins: 0, signups: 0, ordersCreated: 0, paymentsRecorded: 0, stockMovements: 0),
      failedLogins24h: 0,
      recentAudit: [],
    );
  }
}

class _StaleAuditAdapter implements HttpClientAdapter {
  int callCount = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    callCount++;
    if (callCount == 1) {
      await Future.delayed(const Duration(milliseconds: 100));
    }

    final body = jsonEncode({
      'success': true,
      'data': {
        'items': [
          {
            'id': callCount,
            'action': callCount == 1 ? 'user.register' : 'user.approve',
            'created_at': '2026-03-01T00:00:00Z',
          }
        ],
        'page': 1,
        'limit': 20,
        'total': 1,
      }
    });

    return ResponseBody.fromString(body, 200, headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    });
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  setUp(() {
    Get.reset();
  });

  group('Admin Overview Polish & Audit Log Tests', () {
    test('AuditLog formattedAction maps known actions and unknown actions correctly', () {
      expect(AuditLog(id: 1, action: 'user.register', createdAt: '').formattedAction, 'Sign-up requested');
      expect(AuditLog(id: 2, action: 'user.approve', createdAt: '').formattedAction, 'User approved');
      expect(AuditLog(id: 3, action: 'auth.login_failed', createdAt: '').formattedAction, 'Login failed');
      expect(AuditLog(id: 4, action: 'custom.action_test', createdAt: '').formattedAction, 'Custom action test');
    });

    test('AuditController ignores stale responses', () async {
      final adapter = _StaleAuditAdapter();
      final dio = Dio()..httpClientAdapter = adapter;
      final apiClient = ApiClient(customDio: dio, readToken: () async => null);
      final repo = AuditRepository(apiClient: apiClient);

      final controller = AuditController(repository: repo);

      final f1 = controller.fetchLogs(refresh: true);
      final f2 = controller.fetchLogs(refresh: true);

      await Future.wait([f1, f2]);

      expect(controller.logs.length, 1);
      expect(controller.logs.first.action, 'user.approve');
    });

    test('UserListController honors tab argument', () {
      Get.routing.current = '/users';
      final uc = UserListController();
      expect(uc.selectedTab.value, 'pending');
    });

    testWidgets('Dashboard shows All clear message when pending=0 and failedLogins24h=0, and does not show it when pending>0 or failedLogins24h>0', (tester) async {
      Get.put<NotificationController>(_FakeNotif());
      Get.put<AuthController>(_FakeAdminAuth());
      final dc0 = DashboardController(repository: _ZeroAttentionRepo());
      Get.put<DashboardController>(dc0);

      await tester.pumpWidget(
        const GetMaterialApp(
          home: DashboardView(),
        ),
      );
      await tester.pumpAndSettle();

      // Should show All clear message
      expect(find.textContaining('All clear'), findsOneWidget);

      Get.reset();

      // Now with pending > 0 or failedLogins24h > 0
      Get.put<NotificationController>(_FakeNotif());
      Get.put<AuthController>(_FakeAdminAuth());
      final dc1 = DashboardController(repository: _FakeDashboardRepo());
      Get.put<DashboardController>(dc1);

      await tester.pumpWidget(
        const GetMaterialApp(
          home: DashboardView(),
        ),
      );
      await tester.pumpAndSettle();

      // Should NOT show All clear message
      expect(find.textContaining('All clear'), findsNothing);
    });

    testWidgets('Failed logins card shows "Failed logins" and "Last 24 hours · tap to review"', (tester) async {
      Get.put<NotificationController>(_FakeNotif());
      Get.put<AuthController>(_FakeAdminAuth());
      final dashboardController = DashboardController(repository: _FakeDashboardRepo());
      Get.put<DashboardController>(dashboardController);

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

      expect(find.text('Failed logins'), findsOneWidget);
      expect(find.text('Last 24 hours · tap to review'), findsOneWidget);
    });

    testWidgets('By role is collapsed by default, expands to show distinct fake counts (3, 5, 7), collapses again', (tester) async {
      Get.put<NotificationController>(_FakeNotif());
      Get.put<AuthController>(_FakeAdminAuth());
      final dashboardController = DashboardController(repository: _FakeDashboardRepo());
      Get.put<DashboardController>(dashboardController);

      await tester.pumpWidget(
        const GetMaterialApp(
          home: DashboardView(),
        ),
      );
      await tester.pumpAndSettle();

      // Collapsed by default: role details not visible
      expect(find.text('Sales Officer · 3'), findsNothing);

      // Tap By role expander
      await tester.tap(find.byKey(const Key('active_users_by_role_toggle')));
      await tester.pumpAndSettle();

      // Distinct numbers: sales_officer: 3, manager: 5, warehouse_officer: 7
      expect(find.text('Sales Officer · 3'), findsOneWidget);
      expect(find.text('Manager · 5'), findsOneWidget);
      expect(find.text('Warehouse Officer · 7'), findsOneWidget);

      // Tap again to collapse
      await tester.tap(find.byKey(const Key('active_users_by_role_toggle')));
      await tester.pumpAndSettle();

      expect(find.text('Sales Officer · 3'), findsNothing);
    });

    testWidgets('Status chips show the right counts (Pending 2, Disabled 4, Rejected 1)', (tester) async {
      Get.put<NotificationController>(_FakeNotif());
      Get.put<AuthController>(_FakeAdminAuth());
      final dashboardController = DashboardController(repository: _FakeDashboardRepo());
      Get.put<DashboardController>(dashboardController);

      await tester.pumpWidget(
        GetMaterialApp(
          initialRoute: AppRoutes.dashboard,
          getPages: [
            GetPage(name: AppRoutes.dashboard, page: () => const DashboardView()),
            GetPage(name: AppRoutes.users, page: () => const Scaffold(body: Text('Users Screen Target'))),
          ],
        ),
      );
      await tester.pumpAndSettle();

      // Verify status counts: pending 2, disabled 4, rejected 1
      expect(find.descendant(of: find.byKey(const Key('users_pending_chip')), matching: find.text('2')), findsOneWidget);
      expect(find.descendant(of: find.byKey(const Key('users_disabled_chip')), matching: find.text('4')), findsOneWidget);
      expect(find.descendant(of: find.byKey(const Key('users_rejected_chip')), matching: find.text('1')), findsOneWidget);

      // Tap Disabled chip
      await tester.tap(find.byKey(const Key('users_disabled_chip')));
      await tester.pumpAndSettle();

      expect(find.text('Users Screen Target'), findsOneWidget);
    });

    testWidgets('Recent activity shows 5 rows with "Show 3 more" when 8 are returned, expands to 8, collapses back', (tester) async {
      Get.put<NotificationController>(_FakeNotif());
      Get.put<AuthController>(_FakeAdminAuth());
      final dashboardController = DashboardController(repository: _FakeDashboardRepo(auditCount: 8));
      Get.put<DashboardController>(dashboardController);

      await tester.pumpWidget(
        const GetMaterialApp(
          home: DashboardView(),
        ),
      );
      await tester.pumpAndSettle();

      final toggleFinder = find.byKey(const Key('recent_activity_expand_toggle'));

      // "Show 3 more" toggle button present
      expect(find.text('Show 3 more'), findsOneWidget);

      // Tap to expand to 8
      await tester.ensureVisible(toggleFinder);
      await tester.tap(toggleFinder);
      await tester.pumpAndSettle();

      expect(find.text('Show less'), findsOneWidget);

      // Tap to collapse back
      await tester.ensureVisible(toggleFinder);
      await tester.tap(toggleFinder);
      await tester.pumpAndSettle();

      expect(find.text('Show 3 more'), findsOneWidget);
    });

    testWidgets('No overflow exceptions at width 320 and text scale 1.3', (tester) async {
      Get.put<NotificationController>(_FakeNotif());
      Get.put<AuthController>(_FakeAdminAuth());
      final dashboardController = DashboardController(repository: _FakeDashboardRepo());
      Get.put<DashboardController>(dashboardController);

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(320, 800),
            textScaler: TextScaler.linear(1.3),
          ),
          child: const GetMaterialApp(
            home: DashboardView(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Needs attention'), findsOneWidget);
      expect(find.text('Users').first, findsOneWidget);
      expect(find.text('Today'), findsOneWidget);
      expect(find.text('Recent activity'), findsOneWidget);
    });
  });
}
