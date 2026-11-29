import 'package:dio/dio.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/api_exception.dart';
import '../models/approval.dart';

class ApprovalRepository {
  ApprovalRepository({ApiClient? apiClient})
      : _apiClient = apiClient ?? ApiClient.instance;

  final ApiClient _apiClient;

  Future<List<Approval>> getPendingApprovals() async {
    try {
      final response = await _apiClient.dio.get<Map<String, dynamic>>('/approvals/pending');
      final data = response.data?['data'];
      if (data is List) {
        return data
            .whereType<Map<String, dynamic>>()
            .map((e) => Approval.fromJson(e))
            .toList();
      }
      return [];
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    } catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<List<Approval>> getApprovalHistory() async {
    try {
      final response = await _apiClient.dio.get<Map<String, dynamic>>('/approvals/history');
      final data = response.data?['data'];
      if (data is List) {
        return data
            .whereType<Map<String, dynamic>>()
            .map((e) => Approval.fromJson(e))
            .toList();
      }
      return [];
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    } catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<Approval> getApprovalDetails(int id) async {
    try {
      final response = await _apiClient.dio.get<Map<String, dynamic>>('/approvals/$id');
      final data = response.data?['data'];
      if (data is Map<String, dynamic>) {
        return Approval.fromJson(data);
      }
      throw const ApiException(message: 'Approval details not found');
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    } catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<Approval> decideApproval(
    int id, {
    required String decision,
    String? comment,
  }) async {
    try {
      final payload = <String, dynamic>{
        'decision': decision,
      };
      if (comment != null && comment.trim().isNotEmpty) {
        payload['comment'] = comment.trim();
      }

      final response = await _apiClient.dio.post<Map<String, dynamic>>(
        '/approvals/$id/decision',
        data: payload,
      );
      final data = response.data?['data'];
      if (data is Map<String, dynamic>) {
        return Approval.fromJson(data);
      }
      throw const ApiException(message: 'Failed to process approval decision');
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    } catch (e) {
      throw ApiException.fromDioException(e);
    }
  }
}
