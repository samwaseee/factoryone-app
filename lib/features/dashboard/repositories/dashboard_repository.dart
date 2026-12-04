import 'package:dio/dio.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/api_exception.dart';
import '../models/admin_overview.dart';
import '../models/dashboard_summary.dart';

class DashboardRepository {
  DashboardRepository({ApiClient? apiClient})
      : _apiClient = apiClient ?? ApiClient.instance;

  final ApiClient _apiClient;

  Future<DashboardSummary> getSummary() async {
    try {
      final response = await _apiClient.dio.get<Map<String, dynamic>>('/dashboard/summary');
      final data = response.data?['data'];
      if (data is Map<String, dynamic>) {
        return DashboardSummary.fromJson(data);
      }
      throw const ApiException(message: 'Invalid dashboard summary response format');
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    } catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<AdminOverview> getAdminOverview() async {
    try {
      final response = await _apiClient.dio.get<Map<String, dynamic>>('/admin/overview');
      final data = response.data?['data'];
      if (data is Map<String, dynamic>) {
        return AdminOverview.fromJson(data);
      }
      throw const ApiException(message: 'Invalid admin overview response format');
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    } catch (e) {
      throw ApiException.fromDioException(e);
    }
  }
}
