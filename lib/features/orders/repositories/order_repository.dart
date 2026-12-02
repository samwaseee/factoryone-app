import 'package:dio/dio.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/api_exception.dart';
import '../../../core/utils/current_payment_user.dart';
import '../../../core/utils/payment_request.dart';
import '../../availability/models/stock_availability.dart';
import '../models/payment.dart';
import '../models/sales_order.dart';

class OrderRepository {
  OrderRepository({
    ApiClient? apiClient,
    String Function()? userIdProvider,
  })  : _apiClient = apiClient ?? ApiClient.instance,
        _userIdProvider = userIdProvider ?? currentPaymentUserId;

  final ApiClient _apiClient;
  final String Function() _userIdProvider;

  Future<SalesOrderPaginatedResponse> getOrders({
    String? status,
    int? customerId,
    bool? mine,
    String? search,
    bool? unpaid,
    int page = 1,
    int limit = 20,
  }) async {
    try {
      final query = <String, dynamic>{
        'page': page,
        'limit': limit,
      };
      if (status != null && status != 'all') query['status'] = status;
      if (customerId != null) query['customer_id'] = customerId;
      if (mine == true) query['mine'] = true;
      if (search != null && search.trim().isNotEmpty) query['search'] = search.trim();
      if (unpaid == true) query['payment'] = 'unpaid';

      final response = await _apiClient.dio.get<Map<String, dynamic>>(
        '/sales-orders',
        queryParameters: query,
      );

      final data = response.data?['data'];
      if (data is Map<String, dynamic>) {
        final rawItems = data['items'] as List? ?? [];
        final items = rawItems
            .whereType<Map<String, dynamic>>()
            .map((e) => SalesOrder.fromJson(e))
            .toList();
        return SalesOrderPaginatedResponse(
          items: items,
          page: (data['page'] as num? ?? page).toInt(),
          limit: (data['limit'] as num? ?? limit).toInt(),
          total: (data['total'] as num? ?? items.length).toInt(),
        );
      }
      throw const ApiException(message: 'Invalid response for sales orders');
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    } catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<SalesOrder> getOrderDetails(int id) async {
    try {
      final response = await _apiClient.dio.get<Map<String, dynamic>>('/sales-orders/$id');
      final data = response.data?['data'];
      if (data is Map<String, dynamic>) {
        return SalesOrder.fromJson(data);
      }
      throw const ApiException(message: 'Sales order details not found');
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    } catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<SalesOrder> createOrder({
    required int customerId,
    required int warehouseId,
    required List<Map<String, dynamic>> items,
    String? note,
  }) async {
    try {
      final payload = <String, dynamic>{
        'customer_id': customerId,
        'warehouse_id': warehouseId,
        'items': items,
      };
      if (note != null && note.trim().isNotEmpty) {
        payload['note'] = note.trim();
      }

      final response = await _apiClient.dio.post<Map<String, dynamic>>(
        '/sales-orders',
        data: payload,
      );
      final data = response.data?['data'];
      if (data is Map<String, dynamic>) {
        return SalesOrder.fromJson(data);
      }
      throw const ApiException(message: 'Failed to parse created sales order');
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    } catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<SalesOrder> confirmOrder(int id, {Map<String, dynamic>? body}) async {
    try {
      final response = await _apiClient.dio.post<Map<String, dynamic>>(
        '/sales-orders/$id/confirm',
        data: body,
      );
      final data = response.data?['data'];
      if (data is Map<String, dynamic>) {
        return SalesOrder.fromJson(data);
      }
      throw const ApiException(message: 'Failed to parse confirmed sales order');
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    } catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<SalesOrder> cancelOrder(int id) async {
    try {
      final response = await _apiClient.dio.post<Map<String, dynamic>>(
        '/sales-orders/$id/cancel',
      );
      final data = response.data?['data'];
      if (data is Map<String, dynamic>) {
        return SalesOrder.fromJson(data);
      }
      throw const ApiException(message: 'Failed to parse cancelled sales order');
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    } catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<Payment> recordPayment(
    int orderId, {
    required String amount,
    required String method,
    String? reference,
  }) async {
    final canonicalAmount = normalizePaymentAmount(amount);
    final sentReference = reference?.trim() ?? '';
    final key = PaymentRequestKey(
      userId: _userIdProvider(),
      operation: 'order_payment',
      targetId: orderId.toString(),
      amount: canonicalAmount,
      method: method,
      reference: sentReference,
    );
    final requestId = PendingPaymentRequestStore.instance.getOrCreate(key);

    Object? failure;
    try {
      final payload = <String, dynamic>{
        'amount': canonicalAmount,
        'method': method,
        'request_id': requestId,
      };
      if (sentReference.isNotEmpty) {
        payload['reference'] = sentReference;
      }

      final response = await _apiClient.dio.post<Map<String, dynamic>>(
        '/sales-orders/$orderId/payments',
        data: payload,
      );
      final data = response.data?['data'];
      if (data is Map<String, dynamic>) {
        return Payment.fromJson(data);
      }
      throw const ApiException(message: 'Failed to parse payment response');
    } on DioException catch (e) {
      failure = e;
      throw ApiException.fromDioException(e);
    } catch (e) {
      failure = e;
      throw ApiException.fromDioException(e);
    } finally {
      if (failure == null || !shouldRetainPendingPaymentRequest(failure)) {
        PendingPaymentRequestStore.instance.resolve(key);
      }
    }
  }

  Future<List<StockAvailability>> getAvailability({
    int? warehouseId,
    int? productId,
    String? search,
  }) async {
    try {
      final query = <String, dynamic>{};
      if (warehouseId != null) query['warehouse_id'] = warehouseId;
      if (productId != null) query['product_id'] = productId;
      if (search != null && search.trim().isNotEmpty) query['search'] = search.trim();

      final response = await _apiClient.dio.get<Map<String, dynamic>>(
        '/stock/availability',
        queryParameters: query,
      );
      final data = response.data?['data'];
      if (data is Map<String, dynamic>) {
        final rawItems = data['items'] as List? ?? [];
        return rawItems
            .whereType<Map<String, dynamic>>()
            .map((e) => StockAvailability.fromJson(e))
            .toList();
      }
      return [];
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    } catch (e) {
      throw ApiException.fromDioException(e);
    }
  }
}
