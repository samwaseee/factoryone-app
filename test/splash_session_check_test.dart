// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'package:factoryone/app_routes.dart';
import 'package:factoryone/core/api/api_exception.dart';
import 'package:factoryone/core/constants/app_roles.dart';
import 'package:factoryone/core/utils/secure_token_storage.dart';
import 'package:factoryone/features/auth/controllers/auth_controller.dart';
import 'package:factoryone/features/auth/controllers/splash_controller.dart';
import 'package:factoryone/features/auth/models/user.dart';
import 'package:factoryone/features/auth/repositories/auth_repository.dart';
import 'package:factoryone/features/auth/repositories/health_repository.dart';
import 'package:factoryone/features/auth/views/splash_view.dart';

class FakeTokenStorageForSplash extends SecureTokenStorage {
  FakeTokenStorageForSplash({this.initialToken});

  String? initialToken;
  bool wasTokenCleared = false;

  @override
  Future<String?> readToken() async {
    return initialToken;
  }

  @override
  Future<void> writeToken(String token) async {
    initialToken = token;
    wasTokenCleared = false;
  }

  @override
  Future<void> clearToken() async {
    initialToken = null;
    wasTokenCleared = true;
  }
}

class FakeHealthRepoForSplash extends HealthRepository {
  FakeHealthRepoForSplash({this.isHealthy = true});

  bool isHealthy;
  int healthCallCount = 0;

  @override
  Future<bool> checkHealth() async {
    healthCallCount++;
    return isHealthy;
  }
}

class FakeAuthRepoForSplash extends AuthRepository {
  FakeAuthRepoForSplash({
    this.shouldThrow401 = false,
    this.shouldThrowTimeout = false,
  });

  bool shouldThrow401;
  bool shouldThrowTimeout;
  int meCallCount = 0;

  @override
  Future<User> me() async {
    meCallCount++;
    if (shouldThrow401) {
      throw const ApiException(
        statusCode: 401,
        message: 'Unauthorized: Invalid token',
      );
    }
    if (shouldThrowTimeout) {
      throw const ApiException(
        message: 'Connection timed out',
      );
    }
    return const User(
      id: '1',
      name: 'Test Officer',
      email: 'officer@factoryone.com',
      role: AppRole.warehouse_officer,
    );
  }
}

void main() {
  tearDown(() {
    Get.reset();
  });

  group('SplashController session check tests with fakes', () {
    testWidgets('token + ok -> navigates to dashboard route', (tester) async {
      final tokenStorage = FakeTokenStorageForSplash(initialToken: 'valid-test-token');
      final healthRepo = FakeHealthRepoForSplash(isHealthy: true);
      final authRepo = FakeAuthRepoForSplash();
      final authController = AuthController(
        repository: authRepo,
        healthRepository: healthRepo,
        sleep: (_) => Future<void>.value(),
      );

      final splashController = SplashController(
        tokenStorage,
        authController,
        healthRepository: healthRepo,
        sleep: (_) => Future<void>.value(),
      );

      Get.put<AuthController>(authController);
      Get.put<SplashController>(splashController);

      await tester.pumpWidget(
        GetMaterialApp(
          initialRoute: AppRoutes.splash,
          getPages: [
            GetPage(name: AppRoutes.splash, page: () => const SplashView()),
            GetPage(name: AppRoutes.dashboard, page: () => const Scaffold(body: Text('Dashboard View'))),
            GetPage(name: AppRoutes.login, page: () => const Scaffold(body: Text('Login View'))),
          ],
        ),
      );

      await tester.pumpAndSettle();

      expect(healthRepo.healthCallCount, 1);
      expect(authRepo.meCallCount, 1);
      expect(tokenStorage.wasTokenCleared, isFalse);
      expect(Get.currentRoute, AppRoutes.dashboard);
      expect(find.text('Dashboard View'), findsOneWidget);
    });

    testWidgets('token + 401 -> token cleared and navigates to login route', (tester) async {
      final tokenStorage = FakeTokenStorageForSplash(initialToken: 'expired-test-token');
      final healthRepo = FakeHealthRepoForSplash(isHealthy: true);
      final authRepo = FakeAuthRepoForSplash(shouldThrow401: true);
      final authController = AuthController(
        repository: authRepo,
        healthRepository: healthRepo,
        sleep: (_) => Future<void>.value(),
      );

      final splashController = SplashController(
        tokenStorage,
        authController,
        healthRepository: healthRepo,
        sleep: (_) => Future<void>.value(),
      );

      Get.put<AuthController>(authController);
      Get.put<SplashController>(splashController);

      await tester.pumpWidget(
        GetMaterialApp(
          initialRoute: AppRoutes.splash,
          getPages: [
            GetPage(name: AppRoutes.splash, page: () => const SplashView()),
            GetPage(name: AppRoutes.dashboard, page: () => const Scaffold(body: Text('Dashboard View'))),
            GetPage(name: AppRoutes.login, page: () => const Scaffold(body: Text('Login View'))),
          ],
        ),
      );

      await tester.pumpAndSettle();

      expect(healthRepo.healthCallCount, 1);
      expect(authRepo.meCallCount, 1);
      expect(tokenStorage.wasTokenCleared, isTrue);
      expect(Get.currentRoute, AppRoutes.login);
      expect(find.text('Login View'), findsOneWidget);
    });

    testWidgets('token + timeout / unreachable -> token kept, stays on splash, Retry button visible, Retry reruns checkSession', (tester) async {
      final tokenStorage = FakeTokenStorageForSplash(initialToken: 'saved-token');
      final healthRepo = FakeHealthRepoForSplash(isHealthy: false); // server cold start / unreachable
      final authRepo = FakeAuthRepoForSplash();
      final authController = AuthController(
        repository: authRepo,
        healthRepository: healthRepo,
        sleep: (_) => Future<void>.value(),
      );

      final splashController = SplashController(
        tokenStorage,
        authController,
        healthRepository: healthRepo,
        sleep: (_) => Future<void>.value(),
      );

      Get.put<AuthController>(authController);
      Get.put<SplashController>(splashController);

      await tester.pumpWidget(
        GetMaterialApp(
          initialRoute: AppRoutes.splash,
          getPages: [
            GetPage(name: AppRoutes.splash, page: () => const SplashView()),
            GetPage(name: AppRoutes.dashboard, page: () => const Scaffold(body: Text('Dashboard View'))),
            GetPage(name: AppRoutes.login, page: () => const Scaffold(body: Text('Login View'))),
          ],
        ),
      );

      // Finish failed attempts with 0-delay sleep
      await tester.pumpAndSettle();

      // Token kept! Route unchanged!
      expect(tokenStorage.wasTokenCleared, isFalse);
      expect(tokenStorage.initialToken, 'saved-token');
      expect(Get.currentRoute, AppRoutes.splash);

      // Splash view displays unreachable message and Retry button
      expect(find.text('Server is not responding'), findsOneWidget);
      expect(find.widgetWithText(FilledButton, 'Retry'), findsOneWidget);

      // Now server wakes up, user taps Retry
      healthRepo.isHealthy = true;
      await tester.tap(find.widgetWithText(FilledButton, 'Retry'));
      await tester.pumpAndSettle();

      // Successfully redirected to dashboard after retry
      expect(Get.currentRoute, AppRoutes.dashboard);
      expect(find.text('Dashboard View'), findsOneWidget);
    });

    testWidgets('no token -> navigates straight to login without any network call', (tester) async {
      final tokenStorage = FakeTokenStorageForSplash(initialToken: null);
      final healthRepo = FakeHealthRepoForSplash(isHealthy: true);
      final authRepo = FakeAuthRepoForSplash();
      final authController = AuthController(
        repository: authRepo,
        healthRepository: healthRepo,
        sleep: (_) => Future<void>.value(),
      );

      final splashController = SplashController(
        tokenStorage,
        authController,
        healthRepository: healthRepo,
        sleep: (_) => Future<void>.value(),
      );

      Get.put<AuthController>(authController);
      Get.put<SplashController>(splashController);

      await tester.pumpWidget(
        GetMaterialApp(
          initialRoute: AppRoutes.splash,
          getPages: [
            GetPage(name: AppRoutes.splash, page: () => const SplashView()),
            GetPage(name: AppRoutes.dashboard, page: () => const Scaffold(body: Text('Dashboard View'))),
            GetPage(name: AppRoutes.login, page: () => const Scaffold(body: Text('Login View'))),
          ],
        ),
      );

      await tester.pumpAndSettle();

      // Zero network calls made!
      expect(healthRepo.healthCallCount, 0);
      expect(authRepo.meCallCount, 0);
      expect(Get.currentRoute, AppRoutes.login);
      expect(find.text('Login View'), findsOneWidget);
    });
  });
}
