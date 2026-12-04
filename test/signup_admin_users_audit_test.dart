// ignore_for_file: overridden_fields, deprecated_member_use
import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:factoryone/app_routes.dart';
import 'package:factoryone/core/api/api_client.dart';
import 'package:factoryone/core/constants/app_roles.dart';
import 'package:factoryone/features/auth/controllers/auth_controller.dart';
import 'package:factoryone/features/auth/repositories/auth_repository.dart';
import 'package:factoryone/features/auth/repositories/health_repository.dart';
import 'package:factoryone/features/auth/views/login_view.dart';
import 'package:factoryone/features/auth/views/register_view.dart';
import 'package:factoryone/features/users/controllers/user_list_controller.dart';
import 'package:factoryone/features/users/repositories/user_repository.dart';
import 'package:factoryone/features/users/views/user_list_view.dart';
import 'package:factoryone/features/dashboard/controllers/dashboard_controller.dart';
import 'package:factoryone/features/dashboard/models/admin_overview.dart';
import 'package:factoryone/features/dashboard/models/dashboard_summary.dart';
import 'package:factoryone/features/dashboard/repositories/dashboard_repository.dart';
import 'package:factoryone/features/dashboard/views/dashboard_view.dart';
import 'package:factoryone/features/notifications/controllers/notification_controller.dart';
import 'package:factoryone/features/auth/models/user.dart';

class _FakeAuthAdapter implements HttpClientAdapter {
  int statusCode = 200;
  Map<String, dynamic>? responseData;
  Map<String, dynamic>? capturedData;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    capturedData = options.data is Map ? options.data as Map<String, dynamic> : null;

    final body = jsonEncode({
      'success': statusCode < 400,
      'data': responseData ?? {'message': 'Success'},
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

class _FakeUsersAdapter implements HttpClientAdapter {
  Map<String, dynamic>? capturedData;
  String? lastPath;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    lastPath = options.path;
    capturedData = options.data is Map ? options.data as Map<String, dynamic> : null;

    final body = jsonEncode({
      'success': true,
      'data': {
        'items': [
          {
            'id': 10,
            'employee_id': 'EMP-0010',
            'name': 'Pending User',
            'email': 'pending@example.com',
            'status': 'pending',
            'created_at': '2026-03-01T00:00:00Z',
          }
        ],
        'page': 1,
        'limit': 20,
        'total': 1,
      }
    });

    return ResponseBody.fromString(
      body,
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class _FakeHealthRepo extends HealthRepository {
  @override
  Future<bool> checkHealth() async => true;
}

class _FakeAdminAuthController extends GetxController implements AuthController {
  _FakeAdminAuthController([this.role = AppRole.admin]);
  final AppRole role;

  @override
  final Rxn<User> currentUser = Rxn<User>();

  @override
  void onInit() {
    super.onInit();
    currentUser.value = User(
      id: '1',
      name: 'Test User',
      email: 'test@factoryone.com',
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
      users: AdminUsersOverview(active: 10, pending: 0, rejected: 0, disabled: 0, activeByRole: {}),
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

void main() {
  setUp(() {
    Get.reset();
  });

  group('Sign-Up, Login Errors, Users & Audit Tests', () {
    test('AuthRepository register success returns message', () async {
      final adapter = _FakeAuthAdapter()
        ..statusCode = 202
        ..responseData = {'message': 'Sign up request received successfully'};
      final dio = Dio()..httpClientAdapter = adapter;
      final apiClient = ApiClient(customDio: dio, readToken: () async => null);
      final repo = AuthRepository(apiClient: apiClient);

      final msg = await repo.register(
        name: 'Test User',
        email: 'test@example.com',
        password: 'password1234',
      );

      expect(msg, 'Sign up request received successfully');
      expect(adapter.capturedData?['email'], 'test@example.com');
    });

    test('AuthRepository register handles 429 rate limit', () async {
      final adapter = _FakeAuthAdapter()..statusCode = 429;
      final dio = Dio()..httpClientAdapter = adapter;
      final apiClient = ApiClient(customDio: dio, readToken: () async => null);
      final repo = AuthRepository(apiClient: apiClient);

      expect(
        () => repo.register(name: 'A', email: 'a@b.com', password: 'password123'),
        throwsA(isA<Exception>()),
      );
    });

    test('UserRepository approveUser calls correct endpoint and body', () async {
      final adapter = _FakeUsersAdapter();
      final dio = Dio()..httpClientAdapter = adapter;
      final apiClient = ApiClient(customDio: dio, readToken: () async => null);
      final repo = UserRepository(apiClient: apiClient);

      await repo.approveUser(10, role: 'sales_officer', managerId: 2);

      expect(adapter.lastPath, '/admin/users/10/approve');
      expect(adapter.capturedData?['role'], 'sales_officer');
      expect(adapter.capturedData?['manager_id'], 2);
    });

    test('UserRepository rejectUser calls correct endpoint and reason', () async {
      final adapter = _FakeUsersAdapter();
      final dio = Dio()..httpClientAdapter = adapter;
      final apiClient = ApiClient(customDio: dio, readToken: () async => null);
      final repo = UserRepository(apiClient: apiClient);

      await repo.rejectUser(10, reason: 'Incomplete documentation');

      expect(adapter.lastPath, '/admin/users/10/reject');
      expect(adapter.capturedData?['reason'], 'Incomplete documentation');
    });

    testWidgets('RegisterView validation prevents weak passwords or invalid emails', (tester) async {
      Get.put<AuthController>(AuthController(healthRepository: _FakeHealthRepo()));

      await tester.pumpWidget(
        const GetMaterialApp(home: RegisterView()),
      );
      await tester.pumpAndSettle();

      final submitButton = find.text('Submit Sign-Up Request');
      await tester.ensureVisible(submitButton);
      await tester.tap(submitButton);
      await tester.pumpAndSettle();

      expect(find.text('Name is required'), findsOneWidget);
      expect(find.text('Email is required'), findsOneWidget);

      // Enter short password
      await tester.enterText(find.byType(TextFormField).at(3), 'short');
      await tester.ensureVisible(submitButton);
      await tester.tap(submitButton);
      await tester.pumpAndSettle();

      expect(find.text('Password must be at least 10 characters'), findsOneWidget);
    });

    testWidgets('Admin dashboard shows Users and Audit Log module cards while other roles do not', (tester) async {
      // 1. Admin sees Users and Audit Log
      Get.put<AuthController>(_FakeAdminAuthController(AppRole.admin));
      final adminController = _FakeDashboardController(role: AppRole.admin);
      adminController.summary.value = const DashboardSummary();
      Get.put<DashboardController>(adminController);

      await tester.pumpWidget(
        const GetMaterialApp(home: DashboardView()),
      );
      await tester.pumpAndSettle();

      expect(find.text('Users').first, findsOneWidget);
      expect(find.text('Audit Log'), findsOneWidget);

      Get.reset();

      // 2. Sales Officer does NOT see Users and Audit Log
      Get.put<AuthController>(_FakeAdminAuthController(AppRole.sales_officer));
      final salesController = _FakeDashboardController(role: AppRole.sales_officer);
      salesController.summary.value = const DashboardSummary();
      Get.put<DashboardController>(salesController);

      await tester.pumpWidget(
        const GetMaterialApp(home: DashboardView()),
      );
      await tester.pumpAndSettle();

      expect(find.text('Users'), findsNothing);
      expect(find.text('Audit Log'), findsNothing);
    });

    testWidgets('UserListView shows pending tabs and items', (tester) async {
      Get.put<AuthController>(_FakeAdminAuthController(AppRole.admin));
      final adapter = _FakeUsersAdapter();
      final dio = Dio()..httpClientAdapter = adapter;
      final apiClient = ApiClient(customDio: dio, readToken: () async => null);
      final repo = UserRepository(apiClient: apiClient);

      final controller = UserListController(repository: repo);
      Get.put<UserListController>(controller);

      await tester.pumpWidget(
        const GetMaterialApp(home: UserListView()),
      );
      await tester.pumpAndSettle();

      expect(find.text('Pending').first, findsOneWidget);
      expect(find.text('Active'), findsOneWidget);
      expect(find.text('Pending User'), findsOneWidget);
      expect(find.text('ID: EMP-0010'), findsOneWidget);
    });

    testWidgets('fail login -> Create account (no stale banner) -> Back to Login -> no stale banner', (tester) async {
      final authRepo = AuthRepository();
      final healthRepo = _FakeHealthRepo();
      final controller = AuthController(repository: authRepo, healthRepository: healthRepo);
      Get.put<AuthController>(controller);

      await tester.pumpWidget(
        GetMaterialApp(
          initialRoute: AppRoutes.login,
          getPages: [
            GetPage(name: AppRoutes.login, page: () => const LoginView()),
            GetPage(name: AppRoutes.register, page: () => const RegisterView()),
          ],
        ),
      );
      await tester.pumpAndSettle();

      controller.loginErrorMessage.value = 'Invalid credentials';
      await tester.pump();
      expect(find.text('Invalid credentials'), findsOneWidget);

      // Tap Create account
      await tester.tap(find.text('Create account'));
      await tester.pumpAndSettle();

      // Register view should have no stale error banner from login
      expect(find.text('Invalid credentials'), findsNothing);
      expect(find.text('Request an Account'), findsOneWidget);

      // Go back to login
      Get.offAllNamed<void>(AppRoutes.login);
      await tester.pumpAndSettle();

      // Login screen has no stale banner
      expect(find.text('Invalid credentials'), findsNothing);
    });
  });
}
