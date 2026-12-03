// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'package:factoryone/core/constants/app_roles.dart';
import 'package:factoryone/features/auth/controllers/auth_controller.dart';
import 'package:factoryone/features/auth/models/static_demo_accounts.dart';
import 'package:factoryone/features/auth/models/user.dart';
import 'package:factoryone/features/auth/repositories/auth_repository.dart';
import 'package:factoryone/features/auth/repositories/health_repository.dart';
import 'package:factoryone/features/auth/views/login_view.dart';

const fakeDemoPassword = 'fake-demo-password';

class FakeHealthRepoForWidgetTest extends HealthRepository {
  FakeHealthRepoForWidgetTest({this.isHealthy = true});
  bool isHealthy;

  @override
  Future<bool> checkHealth() async {
    return isHealthy;
  }
}

class FakeAuthRepoForWidgetTest extends AuthRepository {
  @override
  Future<User> login(String email, String password) async {
    return const User(
      id: '1',
      name: 'Super Admin',
      email: 'admin@factoryone.com',
      role: AppRole.admin,
    );
  }
}

void main() {
  tearDown(() {
    Get.reset();
  });

  group('LoginView server status and demo accounts widget tests', () {
    testWidgets('shows waking-up text while checking, and Sign In is disabled', (tester) async {
      final authRepo = FakeAuthRepoForWidgetTest();
      final healthRepo = FakeHealthRepoForWidgetTest(isHealthy: false);
      final controller = AuthController(
        repository: authRepo,
        healthRepository: healthRepo,
        sleep: (_) => Future<void>.value(),
      );

      Get.put<AuthController>(controller);

      await tester.pumpWidget(
        const GetMaterialApp(
          home: LoginView(),
        ),
      );

      // In checking state before pumpAndSettle completes all retries
      controller.serverStatus.value = ServerStatus.checking;
      await tester.pump();

      expect(
        find.text('Waking up the server, this can take up to a minute...'),
        findsOneWidget,
      );

      final signInButton = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Sign In'),
      );
      expect(signInButton.onPressed, isNull);

      // Finish any async tasks cleanly
      await tester.pump(const Duration(milliseconds: 100));
    });

    testWidgets('after ready: hides waking-up text, enables Sign In button', (tester) async {
      final authRepo = FakeAuthRepoForWidgetTest();
      final healthRepo = FakeHealthRepoForWidgetTest(isHealthy: true);
      final controller = AuthController(
        repository: authRepo,
        healthRepository: healthRepo,
        sleep: (_) => Future<void>.value(),
      );

      Get.put<AuthController>(controller);

      await tester.pumpWidget(
        const GetMaterialApp(
          home: LoginView(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));

      expect(
        find.text('Waking up the server, this can take up to a minute...'),
        findsNothing,
      );
      expect(find.text('Server is not responding'), findsNothing);

      final signInButton = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Sign In'),
      );
      expect(signInButton.onPressed, isNotNull);
    });

    testWidgets('when unreachable: shows "Server is not responding" with Retry, Sign In is disabled, and Retry triggers wakeServer', (tester) async {
      final authRepo = FakeAuthRepoForWidgetTest();
      final healthRepo = FakeHealthRepoForWidgetTest(isHealthy: false);
      final controller = AuthController(
        repository: authRepo,
        healthRepository: healthRepo,
        sleep: (_) => Future<void>.value(),
      );

      Get.put<AuthController>(controller);

      await tester.pumpWidget(
        const GetMaterialApp(
          home: LoginView(),
        ),
      );
      // Wait for all 6 failed attempts with 0-delay sleep to finish and transition to unreachable
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('Server is not responding'), findsOneWidget);
      expect(find.widgetWithText(TextButton, 'Retry'), findsOneWidget);

      final signInButton = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Sign In'),
      );
      expect(signInButton.onPressed, isNull);

      // Make healthRepo healthy now so when we tap Retry, it transitions checking -> ready
      healthRepo.isHealthy = true;
      await tester.tap(find.widgetWithText(TextButton, 'Retry'));
      await tester.pump(); // immediate frame after tap

      // After finishing Retry, server becomes ready and Sign In becomes enabled
      await tester.pump(const Duration(milliseconds: 100));
      expect(controller.serverStatus.value, ServerStatus.ready);
      expect(find.text('Server is not responding'), findsNothing);

      final readySignInButton = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Sign In'),
      );
      expect(readySignInButton.onPressed, isNotNull);
    });

    testWidgets('demo section is shown when a password is configured', (tester) async {
      final authRepo = FakeAuthRepoForWidgetTest();
      final healthRepo = FakeHealthRepoForWidgetTest();
      final controller = AuthController(
        repository: authRepo,
        healthRepository: healthRepo,
        sleep: (_) => Future<void>.value(),
      );
      Get.put<AuthController>(controller);

      await tester.pumpWidget(
        const GetMaterialApp(home: LoginView(demoPassword: fakeDemoPassword)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Demo Accounts'), findsOneWidget);
      expect(
        find.text('Tap a role chip below to auto-fill demo credentials:'),
        findsOneWidget,
      );
      expect(find.byType(ActionChip), findsNWidgets(kStaticDemoAccounts.length));
      for (final account in kStaticDemoAccounts) {
        expect(
          find.text('${account.role.displayName} (${account.name})'),
          findsOneWidget,
        );
      }
    });

    testWidgets('tapping a static demo chip autofills email and password', (tester) async {
      final authRepo = FakeAuthRepoForWidgetTest();
      final healthRepo = FakeHealthRepoForWidgetTest();
      final controller = AuthController(
        repository: authRepo,
        healthRepository: healthRepo,
        sleep: (_) => Future<void>.value(),
      );
      Get.put<AuthController>(controller);

      await tester.pumpWidget(
        const GetMaterialApp(home: LoginView(demoPassword: fakeDemoPassword)),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.widgetWithText(ActionChip, 'Manager (Manager)'));
      await tester.tap(find.widgetWithText(ActionChip, 'Manager (Manager)'));
      await tester.pump();

      final fields = tester.widgetList<TextField>(find.byType(TextField)).toList();
      expect(fields[0].controller!.text, 'manager@factoryone.com');
      expect(fields[1].controller!.text, fakeDemoPassword);
    });

    testWidgets('with showDemoAccounts false there is no demo section', (tester) async {
      final authRepo = FakeAuthRepoForWidgetTest();
      final healthRepo = FakeHealthRepoForWidgetTest();
      final controller = AuthController(
        repository: authRepo,
        healthRepository: healthRepo,
        sleep: (_) => Future<void>.value(),
      );
      Get.put<AuthController>(controller);

      await tester.pumpWidget(
        const GetMaterialApp(
          home: LoginView(showDemoAccounts: false),
        ),
      );
      await tester.pumpAndSettle();

      // No demo accounts header or chips section
      expect(find.text('Demo Accounts'), findsNothing);
      expect(find.text('Tap a role chip below to auto-fill demo credentials:'), findsNothing);
      expect(find.byType(ActionChip), findsNothing);
    });
  });
}
