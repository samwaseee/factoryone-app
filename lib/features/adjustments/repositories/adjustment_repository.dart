import 'package:dio/dio.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/api_exception.dart';
import '../models/stock_adjustment.dart';

class AdjustmentRepository {
  AdjustmentRepository({ApiClient? apiClient})
      : _apiClient = apiClient ?? ApiClient.instance;

  final ApiClient _apiClient;

  Future<StockAdjustmentResult> createAdjustment({
    required int warehouseId,
    required int productId,
    required String quantityChange,
    required String reason,
  }) async {
    try {
      final payload = buildAdjustmentPayload(
        warehouseId: warehouseId,
        productId: productId,
        quantityChange: quantityChange,
        reason: reason,
      );

      final response = await _apiClient.dio.post<Map<String, dynamic>>(
        '/stock/adjustments',
        data: payload,
      );

      final data = response.data?['data'];
      if (data is Map<String, dynamic>) {
        return StockAdjustmentResult.fromJson(data);
      }
      if (response.data is Map<String, dynamic>) {
        return StockAdjustmentResult.fromJson(response.data!);
      }
      return const StockAdjustmentResult(balance: '');
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    } catch (e) {
      throw ApiException.fromDioException(e);
    }
  }
}
