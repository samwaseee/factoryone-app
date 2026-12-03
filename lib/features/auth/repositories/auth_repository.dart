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

  Future<User> login(String identifier, String password) async {
    try {
      final response = await _apiClient.dio.post<Map<String, dynamic>>(
        '/auth/login',
        data: {
          'identifier': identifier,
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

  Future<String> register({
    required String name,
    required String email,
    String? phone,
    required String password,
    String? note,
  }) async {
    try {
      final payload = <String, dynamic>{
        'name': name.trim(),
        'email': email.trim(),
        'password': password,
      };
      if (phone != null && phone.trim().isNotEmpty) {
        payload['phone'] = phone.trim();
      }
      if (note != null && note.trim().isNotEmpty) {
        payload['note'] = note.trim();
      }

      final response = await _apiClient.dio.post<Map<String, dynamic>>(
        '/auth/register',
        data: payload,
      );

      final resData = response.data;
      final data = resData?['data'];
      if (data is Map<String, dynamic> && data['message'] != null) {
        return data['message'].toString();
      }
      return 'Request sent. An admin will review it and you will be able to log in after approval.';
    } on DioException catch (e) {
      if (e.response?.statusCode == 429) {
        throw const ApiException(statusCode: 429, message: 'Too many attempts, try again later');
      }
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

  Future<void> logout() async {
    await _tokenStorage.clearToken();
  }
}
