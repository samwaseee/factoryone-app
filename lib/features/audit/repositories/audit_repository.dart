import 'package:dio/dio.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/api_exception.dart';
import '../models/audit_log.dart';

class AuditRepository {
  AuditRepository({ApiClient? apiClient})
      : _apiClient = apiClient ?? ApiClient.instance;

  final ApiClient _apiClient;

  Future<AuditLogPaginatedResponse> getAuditLogs({
    String? action,
    String? actorId,
    String? from,
    String? to,
    int page = 1,
    int limit = 20,
  }) async {
    try {
      final query = <String, dynamic>{
        'page': page,
        'limit': limit,
      };
      if (action != null && action.trim().isNotEmpty) query['action'] = action.trim();
      if (actorId != null && actorId.trim().isNotEmpty) query['actor_id'] = actorId.trim();
      if (from != null && from.trim().isNotEmpty) query['from'] = from.trim();
      if (to != null && to.trim().isNotEmpty) query['to'] = to.trim();

      final response = await _apiClient.dio.get<Map<String, dynamic>>(
        '/admin/audit-logs',
        queryParameters: query,
      );

      final data = response.data?['data'];
      if (data is Map<String, dynamic>) {
        final rawItems = data['items'] as List? ?? [];
        final items = rawItems
            .whereType<Map<String, dynamic>>()
            .map((e) => AuditLog.fromJson(e))
            .toList();
        return AuditLogPaginatedResponse(
          items: items,
          page: (data['page'] as num? ?? page).toInt(),
          limit: (data['limit'] as num? ?? limit).toInt(),
          total: (data['total'] as num? ?? items.length).toInt(),
        );
      }
      throw const ApiException(message: 'Invalid response format for audit logs');
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    } catch (e) {
      throw ApiException.fromDioException(e);
    }
  }
}
