import 'package:dio/dio.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/api_exception.dart';
import '../models/stock_transfer.dart';

Map<String, dynamic> buildTransferPayload({
  required int fromWarehouseId,
  required int toWarehouseId,
  required List<Map<String, dynamic>> items,
  String? note,
}) {
  final payload = <String, dynamic>{
    'from_warehouse_id': fromWarehouseId,
    'to_warehouse_id': toWarehouseId,
    'items': items,
  };
  if (note != null && note.trim().isNotEmpty) {
    payload['note'] = note.trim();
  }
  return payload;
}

class TransferRepository {
  TransferRepository({ApiClient? apiClient})
      : _apiClient = apiClient ?? ApiClient.instance;

  final ApiClient _apiClient;

  Future<StockTransferPaginatedResponse> getStockTransfers({
    String? status,
    int? warehouseId,
    int page = 1,
    int limit = 20,
  }) async {
    try {
      final query = <String, dynamic>{
        'page': page,
        'limit': limit,
      };
      if (status != null && status != 'all') query['status'] = status;
      if (warehouseId != null) query['warehouse_id'] = warehouseId;

      final response = await _apiClient.dio.get<Map<String, dynamic>>(
        '/stock-transfers',
        queryParameters: query,
      );

      final data = response.data?['data'];
      if (data is Map<String, dynamic>) {
        final rawItems = data['items'] as List? ?? [];
        final items = rawItems
            .whereType<Map<String, dynamic>>()
            .map((e) => StockTransfer.fromJson(e))
            .toList();
        return StockTransferPaginatedResponse(
          items: items,
          page: (data['page'] as num? ?? page).toInt(),
          limit: (data['limit'] as num? ?? limit).toInt(),
          total: (data['total'] as num? ?? items.length).toInt(),
        );
      }
      throw const ApiException(message: 'Invalid stock transfers response format');
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    } catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<StockTransfer> getStockTransferDetails(int id) async {
    try {
      final response = await _apiClient.dio.get<Map<String, dynamic>>('/stock-transfers/$id');
      final data = response.data?['data'];
      if (data is Map<String, dynamic>) {
        return StockTransfer.fromJson(data);
      }
      throw const ApiException(message: 'Stock transfer details not found');
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    } catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<StockTransfer> createStockTransfer({
    required int sourceWarehouseId,
    required int destinationWarehouseId,
    required List<Map<String, dynamic>> items,
    String? note,
  }) async {
    try {
      final payload = buildTransferPayload(
        fromWarehouseId: sourceWarehouseId,
        toWarehouseId: destinationWarehouseId,
        items: items,
        note: note,
      );

      final response = await _apiClient.dio.post<Map<String, dynamic>>(
        '/stock-transfers',
        data: payload,
      );
      final data = response.data?['data'];
      if (data is Map<String, dynamic>) {
        return StockTransfer.fromJson(data);
      }
      throw const ApiException(message: 'Failed to create stock transfer');
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    } catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<StockTransfer> cancelStockTransfer(int id) async {
    try {
      final response = await _apiClient.dio.post<Map<String, dynamic>>(
        '/stock-transfers/$id/cancel',
      );
      final data = response.data?['data'];
      if (data is Map<String, dynamic>) {
        return StockTransfer.fromJson(data);
      }
      throw const ApiException(message: 'Failed to cancel stock transfer');
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    } catch (e) {
      throw ApiException.fromDioException(e);
    }
  }
}
