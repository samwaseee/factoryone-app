import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../../app_routes.dart';
import '../constants/app_config.dart';
import '../utils/secure_token_storage.dart';

class ApiClient {
  ApiClient({
    Dio? customDio,
    Future<String?> Function()? readToken,
  }) : dio = customDio ??
            Dio(
              BaseOptions(
                baseUrl: AppConfig.apiBaseUrl,
                connectTimeout: const Duration(seconds: 30),
                receiveTimeout: const Duration(seconds: 70),
              ),
            ) {
    final tokenReader =
        readToken ?? () => const SecureTokenStorage().readToken();

    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          if (options.extra['skipAuth'] == true) {
            handler.next(options);
            return;
          }

          try {
            final token = await tokenReader();
            if (token != null && token.isNotEmpty) {
              options.headers['Authorization'] = 'Bearer $token';
            }
          } catch (e) {
            debugPrint('Failed to read access token: $e');
          }
          handler.next(options);
        },
        onError: (error, handler) async {
          if (error.response?.statusCode == 401) {
            final path = error.requestOptions.path;
            final isLoginRequest = path.contains('/auth/login');

            if (!isLoginRequest) {
              try {
                await const SecureTokenStorage().clearToken();
              } catch (e) {
                debugPrint('Failed to clear token: $e');
              }
              if (Get.currentRoute != AppRoutes.login) {
                Get.offAllNamed<void>(AppRoutes.login);
              }
            }
          }
          handler.next(error);
        },
      ),
    );
  }

  ApiClient._() : this();

  static final ApiClient instance = ApiClient._();

  final Dio dio;
}
