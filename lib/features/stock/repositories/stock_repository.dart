import 'package:dio/dio.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/api_exception.dart';
import '../models/stock_item.dart';
import '../models/stock_movement.dart';
import '../models/warehouse.dart';

class StockRepository {
  StockRepository({ApiClient? apiClient})
      : _apiClient = apiClient ?? ApiClient.instance;

  final ApiClient _apiClient;

  Future<List<Warehouse>> getWarehouses() async {
    try {
      final response = await _apiClient.dio.get<Map<String, dynamic>>('/warehouses');
      final data = response.data?['data'];
      if (data is Map<String, dynamic>) {
        final rawItems = data['items'] as List? ?? [];
        return rawItems
            .whereType<Map<String, dynamic>>()
            .map((e) => Warehouse.fromJson(e))
            .toList();
      }
      return [];
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    } catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<StockPaginatedResponse> getStock({
    int? warehouseId,
    int? productId,
    int page = 1,
    int limit = 20,
  }) async {
    try {
      final query = <String, dynamic>{
        'page': page,
        'limit': limit,
      };
      if (warehouseId != null) query['warehouse_id'] = warehouseId;
      if (productId != null) query['product_id'] = productId;

      final response = await _apiClient.dio.get<Map<String, dynamic>>(
        '/stock',
        queryParameters: query,
      );

      final data = response.data?['data'];
      if (data is Map<String, dynamic>) {
        final rawItems = data['items'] as List? ?? [];
        final items = rawItems
            .whereType<Map<String, dynamic>>()
            .map((e) => StockItem.fromJson(e))
            .toList();
        return StockPaginatedResponse(
          items: items,
          page: (data['page'] as num? ?? page).toInt(),
          limit: (data['limit'] as num? ?? limit).toInt(),
          total: (data['total'] as num? ?? items.length).toInt(),
        );
      }
      throw const ApiException(message: 'Invalid data structure for stock');
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    } catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<StockMovementPaginatedResponse> getStockMovements({
    int? warehouseId,
    int? productId,
    int page = 1,
    int limit = 20,
  }) async {
    try {
      final query = <String, dynamic>{
        'page': page,
        'limit': limit,
      };
      if (warehouseId != null) query['warehouse_id'] = warehouseId;
      if (productId != null) query['product_id'] = productId;

      final response = await _apiClient.dio.get<Map<String, dynamic>>(
        '/stock/movements',
        queryParameters: query,
      );

      final data = response.data?['data'];
      if (data is Map<String, dynamic>) {
        final rawItems = data['items'] as List? ?? [];
        final items = rawItems
            .whereType<Map<String, dynamic>>()
            .map((e) => StockMovement.fromJson(e))
            .toList();
        return StockMovementPaginatedResponse(
          items: items,
          page: (data['page'] as num? ?? page).toInt(),
          limit: (data['limit'] as num? ?? limit).toInt(),
          total: (data['total'] as num? ?? items.length).toInt(),
        );
      }
      throw const ApiException(message: 'Invalid data structure for stock movements');
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    } catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<void> receiveStock({
    required int warehouseId,
    required int productId,
    required String quantity,
    String? note,
  }) async {
    try {
      final payload = <String, dynamic>{
        'warehouse_id': warehouseId,
        'product_id': productId,
        'quantity': quantity.trim(),
      };
      if (note != null && note.trim().isNotEmpty) {
        payload['note'] = note.trim();
      }

      await _apiClient.dio.post<Map<String, dynamic>>(
        '/stock/in',
        data: payload,
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    } catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<Map<String, dynamic>> receiveStockRaw({
    required int warehouseId,
    required int productId,
    required String quantity,
    String? note,
  }) async {
    try {
      final payload = <String, dynamic>{
        'warehouse_id': warehouseId,
        'product_id': productId,
        'quantity': quantity.trim(),
      };
      if (note != null && note.trim().isNotEmpty) {
        payload['note'] = note.trim();
      }

      final response = await _apiClient.dio.post<Map<String, dynamic>>(
        '/stock/in',
        data: payload,
      );
      final data = response.data?['data'];
      if (data is Map<String, dynamic>) {
        return data;
      }
      return {};
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    } catch (e) {
      throw ApiException.fromDioException(e);
    }
  }
}
