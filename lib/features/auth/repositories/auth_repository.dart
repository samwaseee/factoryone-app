import 'package:dio/dio.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/api_exception.dart';
import '../../../core/utils/secure_token_storage.dart';
import '../models/user.dart';

class AuthRepository {
  AuthRepository({
    ApiClient? apiClient,
    SecureTokenStorage? tokenStorage,
  })  : _apiClient = apiClient ?? ApiClient.instance,
        _tokenStorage = tokenStorage ?? const SecureTokenStorage();

  final ApiClient _apiClient;
  final SecureTokenStorage _tokenStorage;

  Future<User> login(String email, String password) async {
    try {
      final response = await _apiClient.dio.post<Map<String, dynamic>>(
        '/auth/login',
        data: {
          'email': email,
          'password': password,
        },
      );

      final resData = response.data;
      if (resData == null) {
        throw const ApiException(message: 'Empty response received from server');
      }

      final data = resData['data'];
      if (data is Map<String, dynamic>) {
        final token = data['token']?.toString();
        if (token != null && token.isNotEmpty) {
          await _tokenStorage.writeToken(token);
        }

        final userData = data['user'];
        if (userData is Map<String, dynamic>) {
          return User.fromJson(userData);
        }
      }
      throw const ApiException(message: 'User data missing in login response');
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    } catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<User> me() async {
    try {
      final response = await _apiClient.dio.get<Map<String, dynamic>>('/auth/me');
      final resData = response.data;
      if (resData == null) {
        throw const ApiException(message: 'Empty user data payload');
      }
      final userData = resData['data'];
      if (userData is Map<String, dynamic>) {
        return User.fromJson(userData);
      }
      throw const ApiException(message: 'Invalid user payload');
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    } catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<List<DemoAccount>> demoAccounts() async {
    try {
      final response = await _apiClient.dio.get<dynamic>('/auth/demo-accounts');
      final rawData = response.data;
      List<dynamic> list = [];
      if (rawData is List) {
        list = rawData;
      } else if (rawData is Map<String, dynamic>) {
        list = rawData['accounts'] ?? rawData['demoAccounts'] ?? rawData['data'] ?? [];
      }
      return list
          .whereType<Map<String, dynamic>>()
          .map((json) => DemoAccount.fromJson(json))
          .toList();
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    } catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<void> logout() async {
    await _tokenStorage.clearToken();
  }
}
