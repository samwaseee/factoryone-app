// ignore_for_file: use_null_aware_elements
import 'package:dio/dio.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/api_exception.dart';
import '../models/stock_availability.dart';

class AvailabilityRepository {
  AvailabilityRepository({ApiClient? apiClient})
      : _apiClient = apiClient ?? ApiClient.instance;

  final ApiClient _apiClient;

  Future<StockAvailabilityPaginatedResponse> getAvailability({
    int? warehouseId,
    int? productId,
    String? search,
    int page = 1,
    int limit = 20,
  }) async {
    try {
      final query = <String, dynamic>{
        'page': page,
        'limit': limit,
        if (warehouseId != null) 'warehouse_id': warehouseId,
        if (productId != null) 'product_id': productId,
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      };

      final response = await _apiClient.dio.get<Map<String, dynamic>>(
        '/stock/availability',
        queryParameters: query,
      );

      final data = response.data?['data'];
      if (data is Map<String, dynamic>) {
        final rawItems = data['items'] as List? ?? [];
        final items = rawItems
            .whereType<Map<String, dynamic>>()
            .map((e) => StockAvailability.fromJson(e))
            .toList();
        return StockAvailabilityPaginatedResponse(
          items: items,
          page: (data['page'] as num? ?? page).toInt(),
          limit: (data['limit'] as num? ?? limit).toInt(),
          total: (data['total'] as num? ?? items.length).toInt(),
        );
      }
      throw const ApiException(message: 'Invalid stock availability response format');
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    } catch (e) {
      throw ApiException.fromDioException(e);
    }
  }
}
