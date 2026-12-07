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

/// The payments API filters `received_at` (stored in UTC) by calendar date,
/// while the app works in the business time zone, Asia/Dhaka (UTC+06:00).
/// UI dates must therefore be shifted by the +06:00 offset before being sent.
const Duration kDhakaUtcOffset = Duration(hours: 6);

String _apiDateOnly(DateTime utc) =>
    '${utc.year.toString().padLeft(4, '0')}-'
    '${utc.month.toString().padLeft(2, '0')}-'
    '${utc.day.toString().padLeft(2, '0')}';

DateTime? _parseDateOnly(String value) {
  final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(value.trim());
  if (match == null) return null;
  final year = int.parse(match.group(1)!);
  final month = int.parse(match.group(2)!);
  final day = int.parse(match.group(3)!);
  final parsed = DateTime.utc(year, month, day);
  if (parsed.year != year || parsed.month != month || parsed.day != day) {
    return null;
  }
  return parsed;
}

/// Converts a UI date (`YYYY-MM-DD`, Asia/Dhaka) into the UTC date the API
/// needs for the start of that day.
String? formatFromQueryDate(String? from) {
  if (from == null || from.trim().isEmpty) return null;
  final date = _parseDateOnly(from);
  if (date == null) return from.trim();
  return _apiDateOnly(date.subtract(kDhakaUtcOffset));
}

/// Converts a UI date (`YYYY-MM-DD`, Asia/Dhaka) into the UTC date the API
/// needs for the end of that day.
String? formatToQueryDate(String? to) {
  if (to == null || to.trim().isEmpty) return null;
  final date = _parseDateOnly(to);
  if (date == null) return to.trim();
  final endOfDay =
      date.add(const Duration(days: 1)).subtract(const Duration(milliseconds: 1));
  return _apiDateOnly(endOfDay.subtract(kDhakaUtcOffset));
}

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

      final formattedFrom = formatFromQueryDate(from);
      if (formattedFrom != null) query['from'] = formattedFrom;

      final formattedTo = formatToQueryDate(to);
      if (formattedTo != null) query['to'] = formattedTo;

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
