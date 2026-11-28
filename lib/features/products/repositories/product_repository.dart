import 'package:dio/dio.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/api_exception.dart';
import '../models/product.dart';

class ProductPaginatedResponse {
  const ProductPaginatedResponse({
    required this.items,
    required this.page,
    required this.limit,
    required this.total,
  });

  final List<Product> items;
  final int page;
  final int limit;
  final int total;
}

class ProductRepository {
  ProductRepository({ApiClient? apiClient})
      : _apiClient = apiClient ?? ApiClient.instance;

  final ApiClient _apiClient;

  Future<ProductPaginatedResponse> getProducts({
    int page = 1,
    int limit = 20,
    String? search,
  }) async {
    try {
      final query = <String, dynamic>{
        'page': page,
        'limit': limit,
      };
      if (search != null && search.trim().isNotEmpty) query['search'] = search.trim();

      final response = await _apiClient.dio.get<Map<String, dynamic>>(
        '/products',
        queryParameters: query,
      );

      final data = response.data?['data'];
      if (data is Map<String, dynamic>) {
        final rawItems = data['items'] as List? ?? [];
        final items = rawItems
            .whereType<Map<String, dynamic>>()
            .map((e) => Product.fromJson(e))
            .toList();
        return ProductPaginatedResponse(
          items: items,
          page: (data['page'] as num? ?? page).toInt(),
          limit: (data['limit'] as num? ?? limit).toInt(),
          total: (data['total'] as num? ?? items.length).toInt(),
        );
      }
      throw const ApiException(message: 'Invalid products response format');
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    } catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<Product> createProduct({
    required String sku,
    required String name,
    required String unitPrice,
    String? unit,
    String? reorderLevel,
  }) async {
    try {
      final payload = <String, dynamic>{
        'sku': sku.trim(),
        'name': name.trim(),
        'unit_price': unitPrice.trim(),
      };
      if (unit != null && unit.trim().isNotEmpty) payload['unit'] = unit.trim();
      if (reorderLevel != null && reorderLevel.trim().isNotEmpty) {
        payload['reorder_level'] = reorderLevel.trim();
      }

      final response = await _apiClient.dio.post<Map<String, dynamic>>(
        '/products',
        data: payload,
      );
      final data = response.data?['data'];
      if (data is Map<String, dynamic>) {
        return Product.fromJson(data);
      }
      throw const ApiException(message: 'Failed to create product');
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    } catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<Product> updateProduct(int id, Map<String, dynamic> dataPayload) async {
    try {
      final response = await _apiClient.dio.patch<Map<String, dynamic>>(
        '/products/$id',
        data: dataPayload,
      );
      final data = response.data?['data'];
      if (data is Map<String, dynamic>) {
        return Product.fromJson(data);
      }
      throw const ApiException(message: 'Failed to update product');
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    } catch (e) {
      throw ApiException.fromDioException(e);
    }
  }
}
