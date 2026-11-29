Map<String, dynamic>? buildConfirmPayload({
  required bool collectPayment,
  required String amount,
  required String method,
  String? reference,
}) {
  if (!collectPayment) return null;
  final trimmedAmount = amount.trim();
  if (trimmedAmount.isEmpty) return null;

  final paymentMap = <String, dynamic>{
    'amount': trimmedAmount,
    'method': method,
  };
  if (reference != null && reference.trim().isNotEmpty) {
    paymentMap['reference'] = reference.trim();
  }
  return {
    'initial_payment': paymentMap,
  };
}
