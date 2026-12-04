// ignore_for_file: overridden_fields
import 'package:flutter_test/flutter_test.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'dart:convert';
import 'dart:async';
import 'package:dio/dio.dart';
import 'package:get/get.dart';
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
  @override
  Future<AdminOverview> getAdminOverview() async {
    return const AdminOverview(
      users: AdminUsersOverview(active: 10, pending: 0, rejected: 0, disabled: 0, activeByRole: {'sales_officer': 10}),
      pendingPreview: [],
      activityToday: AdminActivityToday(logins: 0, failedLogins: 0, signups: 0, ordersCreated: 0, paymentsRecorded: 0, stockMovements: 0),
      failedLogins24h: 0,
      recentAudit: [
        AdminRecentAuditItem(id: 1, action: 'user.approve', actorName: 'Admin', createdAt: '2026-03-01T00:00:00Z', summary: 'Approved user')
      ],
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

  group('Admin Overview & Audit Log Tests', () {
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

    testWidgets('Admin overview dashboard renders Needs Attention, Users, Today, Recent activity, and All clear zero state', (tester) async {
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

      expect(find.text('Needs attention'), findsOneWidget);
      expect(find.text('All clear — No pending sign-ups or failed login alerts requiring attention.'), findsOneWidget);
      expect(find.text('Users').first, findsOneWidget);
      expect(find.text('Today'), findsOneWidget);
      expect(find.text('Recent activity'), findsOneWidget);

      expect(find.text('User approved'), findsOneWidget);
    });
  });
}
