import 'package:dio/dio.dart';
import 'package:get/get.dart';

import '../../app_routes.dart';
import '../constants/app_config.dart';
import '../utils/secure_token_storage.dart';

class ApiClient {
  ApiClient._()
      : dio = Dio(
          BaseOptions(
            baseUrl: AppConfig.apiBaseUrl,
            connectTimeout: const Duration(seconds: 15),
            receiveTimeout: const Duration(seconds: 15),
          ),
        ) {
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await _tokenStorage.readToken();
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
        onError: (error, handler) async {
          if (error.response?.statusCode == 401) {
            final path = error.requestOptions.path;
            final isLoginRequest = path.contains('/auth/login');

            if (!isLoginRequest) {
              await _tokenStorage.clearToken();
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

  static final ApiClient instance = ApiClient._();

  final Dio dio;
  final SecureTokenStorage _tokenStorage = const SecureTokenStorage();
}
