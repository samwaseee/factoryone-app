class ReceiptAllocation {
  const ReceiptAllocation({
    required this.orderId,
    required this.orderNo,
    required this.applied,
    required this.orderPaidAfter,
    required this.orderOutstandingAfter,
  });

  final int orderId;
  final String orderNo;
  final String applied;
  final String orderPaidAfter;
  final String orderOutstandingAfter;

  factory ReceiptAllocation.fromJson(Map<String, dynamic> json) {
    return ReceiptAllocation(
      orderId: (json['order_id'] as num).toInt(),
      orderNo: (json['order_no'] ?? '').toString(),
      applied: (json['applied'] ?? '0.00').toString(),
      orderPaidAfter: (json['order_paid_after'] ?? '0.00').toString(),
      orderOutstandingAfter: (json['order_outstanding_after'] ?? '0.00').toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'order_id': orderId,
        'order_no': orderNo,
        'applied': applied,
        'order_paid_after': orderPaidAfter,
        'order_outstanding_after': orderOutstandingAfter,
      };
}

class Receipt {
  const Receipt({
    required this.id,
    required this.receiptNo,
    required this.customerId,
    required this.amount,
    required this.method,
    this.reference,
    required this.createdAt,
  });

  final int id;
  final String receiptNo;
  final int customerId;
  final String amount;
  final String method;
  final String? reference;
  final String createdAt;

  factory Receipt.fromJson(Map<String, dynamic> json) {
    return Receipt(
      id: (json['id'] as num).toInt(),
      receiptNo: (json['receipt_no'] ?? '').toString(),
      customerId: (json['customer_id'] as num).toInt(),
      amount: (json['amount'] ?? '0.00').toString(),
      method: (json['method'] ?? '').toString(),
      reference: json['reference']?.toString(),
      createdAt: (json['created_at'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'receipt_no': receiptNo,
        'customer_id': customerId,
        'amount': amount,
        'method': method,
        'reference': reference,
        'created_at': createdAt,
      };
}

class ReceiptResult {
  const ReceiptResult({
    required this.receipt,
    required this.allocations,
    required this.customerOutstandingAfter,
  });

  final Receipt receipt;
  final List<ReceiptAllocation> allocations;
  final String customerOutstandingAfter;

  factory ReceiptResult.fromJson(Map<String, dynamic> json) {
    final receiptMap = json['receipt'] as Map<String, dynamic>? ?? {};
    final rawAllocations = json['allocations'] as List? ?? [];
    final allocations = rawAllocations
        .whereType<Map<String, dynamic>>()
        .map((e) => ReceiptAllocation.fromJson(e))
        .toList();

    return ReceiptResult(
      receipt: Receipt.fromJson(receiptMap),
      allocations: allocations,
      customerOutstandingAfter: (json['customer_outstanding_after'] ?? '0.00').toString(),
    );
  }
}
