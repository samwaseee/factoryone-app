import 'package:dio/dio.dart';

import '../../../core/api/api_client.dart';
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

      final data = response.data;
      if (data == null) {
        throw Exception('Empty response received from server');
      }

      final token = (data['token'] ?? data['accessToken'] ?? data['data']?['token'])?.toString();
      if (token != null && token.isNotEmpty) {
        await _tokenStorage.writeToken(token);
      }

      final userData = data['user'] ?? data['data']?['user'] ?? data;
      if (userData is Map<String, dynamic>) {
        return User.fromJson(userData);
      }
      throw Exception('User data missing in login response');
    } on DioException catch (e) {
      final msg = e.response?.data?['message'] ?? e.message ?? 'Login failed';
      throw Exception(msg);
    }
  }

  Future<User> me() async {
    try {
      final response = await _apiClient.dio.get<Map<String, dynamic>>('/auth/me');
      final data = response.data;
      if (data == null) {
        throw Exception('Empty user data payload');
      }
      final userData = data['user'] ?? data['data'] ?? data;
      if (userData is Map<String, dynamic>) {
        return User.fromJson(userData);
      }
      throw Exception('Invalid user payload');
    } on DioException catch (e) {
      final msg = e.response?.data?['message'] ?? e.message ?? 'Failed to fetch user details';
      throw Exception(msg);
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
      final msg = e.response?.data?['message'] ?? e.message ?? 'Failed to load demo accounts';
      throw Exception(msg);
    }
  }

  Future<void> logout() async {
    await _tokenStorage.clearToken();
  }
}
