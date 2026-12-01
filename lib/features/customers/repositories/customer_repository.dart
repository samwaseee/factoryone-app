import 'package:dio/dio.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/api_exception.dart';
import '../models/customer.dart';

class CustomerRepository {
  CustomerRepository({ApiClient? apiClient})
      : _apiClient = apiClient ?? ApiClient.instance;

  final ApiClient _apiClient;

  Future<CustomerPaginatedResponse> getCustomers({
    int page = 1,
    int limit = 20,
    String? search,
    bool hasDues = false,
    String sort = 'name',
  }) async {
    try {
      final query = <String, dynamic>{
        'page': page,
        'limit': limit,
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
        if (hasDues) 'has_dues': 'true',
        if (sort.trim().isNotEmpty) 'sort': sort.trim(),
      };

      final response = await _apiClient.dio.get<Map<String, dynamic>>(
        '/customers',
        queryParameters: query,
      );

      final data = response.data?['data'];
      if (data is Map<String, dynamic>) {
        final rawItems = data['items'] as List? ?? [];
        final items = rawItems
            .whereType<Map<String, dynamic>>()
            .map((e) => Customer.fromJson(e))
            .toList();
        return CustomerPaginatedResponse(
          items: items,
          page: (data['page'] as num? ?? page).toInt(),
          limit: (data['limit'] as num? ?? limit).toInt(),
          total: (data['total'] as num? ?? items.length).toInt(),
        );
      }
      throw const ApiException(message: 'Invalid data structure for customers');
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    } catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<Customer> getCustomerDetails(int id) async {
    try {
      final response = await _apiClient.dio.get<Map<String, dynamic>>('/customers/$id');
      final data = response.data?['data'];
      if (data is Map<String, dynamic>) {
        return Customer.fromJson(data);
      }
      throw const ApiException(message: 'Customer details not found');
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    } catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<Customer> createCustomer({
    required String name,
    String? phone,
    String? address,
    String? creditLimit,
  }) async {
    try {
      final response = await _apiClient.dio.post<Map<String, dynamic>>(
        '/customers',
        data: {
          'name': name.trim(),
          if (phone != null && phone.trim().isNotEmpty) 'phone': phone.trim(),
          if (address != null && address.trim().isNotEmpty) 'address': address.trim(),
          if (creditLimit != null && creditLimit.trim().isNotEmpty)
            'credit_limit': creditLimit.trim(),
        },
      );
      final data = response.data?['data'];
      if (data is Map<String, dynamic>) {
        return Customer.fromJson(data);
      }
      throw const ApiException(message: 'Failed to parse created customer');
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    } catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<Customer> updateCustomer(int id, Map<String, dynamic> payload) async {
    try {
      final response = await _apiClient.dio.patch<Map<String, dynamic>>(
        '/customers/$id',
        data: payload,
      );
      final data = response.data?['data'];
      if (data is Map<String, dynamic>) {
        return Customer.fromJson(data);
      }
      throw const ApiException(message: 'Failed to parse updated customer');
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    } catch (e) {
      throw ApiException.fromDioException(e);
    }
  }
}
