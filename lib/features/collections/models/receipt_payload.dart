import 'package:decimal/decimal.dart';

import '../../../core/utils/payment_request.dart';
import 'open_order.dart';

Map<String, dynamic> buildReceiptPayload({
  required String amount,
  required String method,
  String? reference,
  String? note,
  String? requestId,
}) {
  final payload = <String, dynamic>{
    'amount': normalizePaymentAmount(amount),
    'method': method,
  };
  if (reference != null && reference.trim().isNotEmpty) {
    payload['reference'] = reference.trim();
  }
  if (note != null && note.trim().isNotEmpty) {
    payload['note'] = note.trim();
  }
  if (requestId != null) {
    payload['request_id'] = requestId;
  }
  return payload;
}

class AllocationPreviewItem {
  const AllocationPreviewItem({
    required this.orderId,
    required this.orderNo,
    required this.outstanding,
    required this.applied,
    required this.outstandingAfter,
    required this.isFull,
  });

  final int orderId;
  final String orderNo;
  final Decimal outstanding;
  final Decimal applied;
  final Decimal outstandingAfter;
  final bool isFull;
}

class AllocationPreviewResult {
  const AllocationPreviewResult({
    required this.items,
    required this.remainder,
  });

  final List<AllocationPreviewItem> items;
  final Decimal remainder;
}

AllocationPreviewResult previewAllocation(List<OpenOrder> orders, Decimal amount) {
  var remainingAmount = amount;
  final items = <AllocationPreviewItem>[];

  for (final order in orders) {
    final outstanding = Decimal.tryParse(order.outstandingAmount.trim()) ?? Decimal.zero;
    Decimal applied = Decimal.zero;
    bool isFull = false;

    if (remainingAmount > Decimal.zero && outstanding > Decimal.zero) {
      if (remainingAmount >= outstanding) {
        applied = outstanding;
        remainingAmount -= outstanding;
        isFull = true;
      } else {
        applied = remainingAmount;
        remainingAmount = Decimal.zero;
        isFull = false;
      }
    }

    final outstandingAfter = outstanding - applied;
    items.add(AllocationPreviewItem(
      orderId: order.id,
      orderNo: order.orderNo,
      outstanding: outstanding,
      applied: applied,
      outstandingAfter: outstandingAfter,
      isFull: isFull,
    ));
  }

  return AllocationPreviewResult(
    items: items,
    remainder: remainingAmount,
  );
}
