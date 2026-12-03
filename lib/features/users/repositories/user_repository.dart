import 'package:dio/dio.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/api_exception.dart';
import '../models/admin_user.dart';

class UserRepository {
  UserRepository({ApiClient? apiClient})
      : _apiClient = apiClient ?? ApiClient.instance;

  final ApiClient _apiClient;

  Future<AdminUserPaginatedResponse> getUsers({
    String? status,
    String? role,
    String? search,
    int page = 1,
    int limit = 20,
  }) async {
    try {
      final query = <String, dynamic>{
        'page': page,
        'limit': limit,
      };
      if (status != null && status.isNotEmpty) query['status'] = status;
      if (role != null && role.isNotEmpty) query['role'] = role;
      if (search != null && search.trim().isNotEmpty) query['search'] = search.trim();

      final response = await _apiClient.dio.get<Map<String, dynamic>>(
        '/admin/users',
        queryParameters: query,
      );

      final data = response.data?['data'];
      if (data is Map<String, dynamic>) {
        final rawItems = data['items'] as List? ?? [];
        final items = rawItems
            .whereType<Map<String, dynamic>>()
            .map((e) => AdminUser.fromJson(e))
            .toList();
        return AdminUserPaginatedResponse(
          items: items,
          page: (data['page'] as num? ?? page).toInt(),
          limit: (data['limit'] as num? ?? limit).toInt(),
          total: (data['total'] as num? ?? items.length).toInt(),
        );
      }
      throw const ApiException(message: 'Invalid response format for admin users');
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    } catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<AdminUser> getUserDetails(int id) async {
    try {
      final response = await _apiClient.dio.get<Map<String, dynamic>>('/admin/users/$id');
      final data = response.data?['data'];
      if (data is Map<String, dynamic>) {
        return AdminUser.fromJson(data);
      }
      throw const ApiException(message: 'User details not found');
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    } catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<AdminUser> approveUser(
    int id, {
    required String role,
    int? managerId,
  }) async {
    try {
      final payload = <String, dynamic>{
        'role': role,
      };
      if (managerId != null) payload['manager_id'] = managerId;

      final response = await _apiClient.dio.post<Map<String, dynamic>>(
        '/admin/users/$id/approve',
        data: payload,
      );

      final data = response.data?['data'];
      if (data is Map<String, dynamic>) {
        return AdminUser.fromJson(data);
      }
      throw const ApiException(message: 'Failed to parse approved user response');
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    } catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<AdminUser> rejectUser(
    int id, {
    required String reason,
  }) async {
    try {
      final response = await _apiClient.dio.post<Map<String, dynamic>>(
        '/admin/users/$id/reject',
        data: {'reason': reason.trim()},
      );

      final data = response.data?['data'];
      if (data is Map<String, dynamic>) {
        return AdminUser.fromJson(data);
      }
      throw const ApiException(message: 'Failed to parse rejected user response');
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    } catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<AdminUser> updateUser(
    int id, {
    String? role,
    String? status,
  }) async {
    try {
      final payload = <String, dynamic>{};
      if (role != null && role.isNotEmpty) payload['role'] = role;
      if (status != null && status.isNotEmpty) payload['status'] = status;

      final response = await _apiClient.dio.patch<Map<String, dynamic>>(
        '/admin/users/$id',
        data: payload,
      );

      final data = response.data?['data'];
      if (data is Map<String, dynamic>) {
        return AdminUser.fromJson(data);
      }
      throw const ApiException(message: 'Failed to parse updated user response');
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    } catch (e) {
      throw ApiException.fromDioException(e);
    }
  }
}
