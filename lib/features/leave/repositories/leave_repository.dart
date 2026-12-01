import 'package:dio/dio.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/api_exception.dart';
import '../models/leave_request.dart';

class LeaveRepository {
  LeaveRepository({ApiClient? apiClient})
      : _apiClient = apiClient ?? ApiClient.instance;

  final ApiClient _apiClient;

  Future<List<LeaveRequest>> getMyLeaveRequests() async {
    try {
      final response = await _apiClient.dio.get<Map<String, dynamic>>('/leave/mine');
      final data = response.data?['data'];
      if (data is List) {
        return data
            .whereType<Map<String, dynamic>>()
            .map((e) => LeaveRequest.fromJson(e))
            .toList();
      }
      return [];
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    } catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<LeaveRequest> createLeaveRequest({
    required String type,
    required String fromDate,
    required String toDate,
    required String reason,
  }) async {
    try {
      final payload = <String, dynamic>{
        'type': type.trim().toLowerCase(),
        'from_date': fromDate.trim(),
        'to_date': toDate.trim(),
        'reason': reason.trim(),
      };

      final response = await _apiClient.dio.post<Map<String, dynamic>>(
        '/leave',
        data: payload,
      );

      final data = response.data?['data'];
      if (data is Map<String, dynamic>) {
        return LeaveRequest.fromJson(data);
      }
      throw const ApiException(message: 'Invalid response format for leave submission');
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    } catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<LeaveRequest> cancelLeaveRequest(int id) async {
    try {
      final response = await _apiClient.dio.post<Map<String, dynamic>>(
        '/leave/$id/cancel',
      );

      final data = response.data?['data'];
      if (data is Map<String, dynamic>) {
        return LeaveRequest.fromJson(data);
      }
      throw const ApiException(message: 'Invalid response format for leave cancellation');
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    } catch (e) {
      throw ApiException.fromDioException(e);
    }
  }
}
