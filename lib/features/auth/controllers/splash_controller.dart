import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../../../app_routes.dart';
import '../../../core/utils/secure_token_storage.dart';
import '../../../core/utils/server_wakeup.dart';
import '../repositories/health_repository.dart';
import 'auth_controller.dart';

class SplashController extends GetxController {
  SplashController(
    this._tokenStorage,
    this._authController, {
    HealthRepository? healthRepository,
    this.sleep,
  }) : _healthRepository = healthRepository ?? HealthRepository();

  final SecureTokenStorage _tokenStorage;
  final AuthController _authController;
  final HealthRepository _healthRepository;
  final Future<void> Function(Duration)? sleep;

  final isLoading = true.obs;
  final isWakingServer = false.obs;
  final errorMessage = RxnString();

  @override
  void onReady() {
    super.onReady();
    unawaited(checkSession());
  }

  Future<void> checkSession() async {
    isLoading.value = true;
    isWakingServer.value = false;
    errorMessage.value = null;

    String? token;
    try {
      token = await _tokenStorage.readToken();
    } catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'authentication',
          context: ErrorDescription('while reading the saved access token'),
        ),
      );
      errorMessage.value = 'Unable to verify your session. Please try again.';
      isLoading.value = false;
      return;
    }

    if (token == null || token.trim().isEmpty) {
      isLoading.value = false;
      Get.offAllNamed<void>(AppRoutes.login);
      return;
    }

    // Token exists: first run waitForServer with HealthRepository.checkHealth
    isWakingServer.value = true;
    final serverUp = await waitForServer(
      _healthRepository.checkHealth,
      sleep: sleep ?? _authController.sleep,
    );
    isWakingServer.value = false;

    if (!serverUp) {
      isLoading.value = false;
      errorMessage.value = 'Server is not responding';
      return;
    }

    // Server is up: call /auth/me via fetchCurrentUser()
    final result = await _authController.fetchCurrentUser();
    isLoading.value = false;

    switch (result) {
      case CurrentUserResult.ok:
        Get.offAllNamed<void>(AppRoutes.dashboard);
        break;
      case CurrentUserResult.unauthorized:
        await _tokenStorage.clearToken();
        Get.offAllNamed<void>(AppRoutes.login);
        break;
      case CurrentUserResult.unreachable:
        errorMessage.value = 'Server is not responding';
        break;
    }
  }
}

