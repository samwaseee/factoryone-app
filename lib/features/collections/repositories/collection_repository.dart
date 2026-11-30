import 'package:dio/dio.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/api_exception.dart';
import '../../../core/utils/current_payment_user.dart';
import '../../../core/utils/payment_request.dart';
import '../../orders/models/payment.dart';
import '../models/customer_ledger_item.dart';
import '../models/open_order.dart';
import '../models/receipt.dart';
import '../models/receipt_payload.dart';

class CollectionRepository {
  CollectionRepository({
    ApiClient? apiClient,
    String Function()? userIdProvider,
  })  : _apiClient = apiClient ?? ApiClient.instance,
        _userIdProvider = userIdProvider ?? currentPaymentUserId;

  final ApiClient _apiClient;
  final String Function() _userIdProvider;

  Future<PaymentPaginatedResponse> getPayments({
    int? customerId,
    int? orderId,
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
      if (customerId != null) query['customer_id'] = customerId;
      if (orderId != null) query['order_id'] = orderId;
      if (from != null && from.trim().isNotEmpty) query['from'] = from.trim();
      if (to != null && to.trim().isNotEmpty) query['to'] = to.trim();

      final response = await _apiClient.dio.get<Map<String, dynamic>>(
        '/payments',
        queryParameters: query,
      );

      final data = response.data?['data'];
      if (data is Map<String, dynamic>) {
        final rawItems = data['items'] as List? ?? [];
        final items = rawItems
            .whereType<Map<String, dynamic>>()
            .map((e) => Payment.fromJson(e))
            .toList();
        return PaymentPaginatedResponse(
          items: items,
          page: (data['page'] as num? ?? page).toInt(),
          limit: (data['limit'] as num? ?? limit).toInt(),
          total: (data['total'] as num? ?? items.length).toInt(),
        );
      }
      throw const ApiException(message: 'Invalid payments response format');
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    } catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<CustomerLedgerPaginatedResponse> getCustomerLedger(
    int customerId, {
    int page = 1,
    int limit = 20,
  }) async {
    try {
      final query = <String, dynamic>{
        'page': page,
        'limit': limit,
      };

      final response = await _apiClient.dio.get<Map<String, dynamic>>(
        '/customers/$customerId/ledger',
        queryParameters: query,
      );

      final data = response.data?['data'];
      if (data is Map<String, dynamic>) {
        final rawItems = data['items'] as List? ?? [];
        final items = rawItems
            .whereType<Map<String, dynamic>>()
            .map((e) => CustomerLedgerItem.fromJson(e))
            .toList();
        return CustomerLedgerPaginatedResponse(
          items: items,
          page: (data['page'] as num? ?? page).toInt(),
          limit: (data['limit'] as num? ?? limit).toInt(),
          total: (data['total'] as num? ?? items.length).toInt(),
        );
      }
      throw const ApiException(message: 'Invalid ledger response format');
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    } catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<OpenOrdersResult> getOpenOrders(int customerId) async {
    try {
      final response = await _apiClient.dio.get<Map<String, dynamic>>(
        '/customers/$customerId/open-orders',
      );
      final data = response.data?['data'];
      if (data is Map<String, dynamic>) {
        return OpenOrdersResult.fromJson(data);
      }
      throw const ApiException(message: 'Invalid open orders response format');
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    } catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<ReceiptResult> createReceipt(
    int customerId, {
    required String amount,
    required String method,
    String? reference,
    String? note,
  }) async {
    final canonicalAmount = normalizePaymentAmount(amount);
    final sentReference = reference?.trim() ?? '';
    final key = PaymentRequestKey(
      userId: _userIdProvider(),
      operation: 'receipt',
      targetId: customerId.toString(),
      amount: canonicalAmount,
      method: method,
      reference: sentReference,
    );
    final requestId = PendingPaymentRequestStore.instance.getOrCreate(key);

    Object? failure;
    try {
      final payload = buildReceiptPayload(
        amount: canonicalAmount,
        method: method,
        reference: reference,
        note: note,
        requestId: requestId,
      );

      final response = await _apiClient.dio.post<Map<String, dynamic>>(
        '/customers/$customerId/receipts',
        data: payload,
      );
      final data = response.data?['data'];
      if (data is Map<String, dynamic>) {
        return ReceiptResult.fromJson(data);
      }
      throw const ApiException(message: 'Invalid receipt response format');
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
}
