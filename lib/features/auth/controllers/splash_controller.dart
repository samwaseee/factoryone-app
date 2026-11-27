import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../../../app_routes.dart';
import '../../../core/utils/secure_token_storage.dart';
import 'auth_controller.dart';

class SplashController extends GetxController {
  SplashController(this._tokenStorage, this._authController);

  final SecureTokenStorage _tokenStorage;
  final AuthController _authController;

  final isLoading = true.obs;
  final errorMessage = RxnString();

  @override
  void onReady() {
    super.onReady();
    unawaited(checkSession());
  }

  Future<void> checkSession() async {
    isLoading.value = true;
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

    if (token != null && token.trim().isNotEmpty) {
      final success = await _authController.fetchCurrentUser();
      isLoading.value = false;
      if (success) {
        Get.offAllNamed<void>(AppRoutes.dashboard);
        return;
      }
    }

    isLoading.value = false;
    await _tokenStorage.clearToken();
    Get.offAllNamed<void>(AppRoutes.login);
  }
}
