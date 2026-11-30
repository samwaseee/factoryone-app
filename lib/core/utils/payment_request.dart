import 'dart:convert';
import 'dart:math';

import 'package:decimal/decimal.dart';

import '../api/api_exception.dart';

const String unconfirmedPaymentMessage =
    "Couldn't confirm the payment. Retrying the same details won't record it twice. Check the ledger before changing them.";

String generatePaymentRequestId() {
  final random = Random.secure();
  final bytes = List<int>.generate(16, (_) => random.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;

  final hex = bytes.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
      '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
}

String normalizePaymentAmount(String amount) {
  final trimmed = amount.trim();
  final parsed = Decimal.tryParse(trimmed);
  if (parsed == null) return trimmed;
  return parsed.toStringAsFixed(2);
}

class PaymentRequestKey {
  const PaymentRequestKey({
    required this.userId,
    required this.operation,
    required this.targetId,
    required this.amount,
    required this.method,
    required this.reference,
  });

  final String userId;
  final String operation;
  final String targetId;
  final String amount;
  final String method;
  final String reference;

  @override
  String toString() => jsonEncode([
        userId,
        operation,
        targetId,
        amount,
        method,
        reference,
      ]);
}

class PendingPaymentRequestStore {
  PendingPaymentRequestStore._();

  static final PendingPaymentRequestStore instance =
      PendingPaymentRequestStore._();

  final Map<String, String> _pending = <String, String>{};

  String getOrCreate(PaymentRequestKey key) {
    final cacheKey = key.toString();
    return _pending.putIfAbsent(cacheKey, generatePaymentRequestId);
  }

  void resolve(PaymentRequestKey key) => _pending.remove(key.toString());

  void clearAll() => _pending.clear();
}

bool shouldRetainPendingPaymentRequest(dynamic error) {
  final apiEx = error is ApiException
      ? error
      : ApiException.fromDioException(error);
  final statusCode = apiEx.statusCode;

  if (statusCode == null) return true;
  if (statusCode == 408) return true;
  return statusCode >= 500;
}

bool isUnconfirmedPaymentFailure(dynamic error) =>
    shouldRetainPendingPaymentRequest(error);

bool isRequestIdConflict(ApiException error) {
  if (error.statusCode != 409) return false;
  final message = error.message.toLowerCase();
  return message.contains('request_id') || message.contains('request id');
}
