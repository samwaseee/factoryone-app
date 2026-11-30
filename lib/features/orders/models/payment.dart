class Payment {
  const Payment({
    required this.id,
    required this.orderId,
    required this.customerId,
    required this.amount,
    required this.method,
    this.reference,
    this.receiptNo,
    this.receivedBy,
    this.receivedAt,
    this.customerName,
    this.orderNo,
    this.receivedByName,
    this.paidAmount,
    this.outstandingAmount,
  });

  final int id;
  final int orderId;
  final int customerId;
  final String amount; // decimal string
  final String method; // cash, bank, mobile
  final String? reference;
  final String? receiptNo;
  final int? receivedBy;
  final String? receivedAt;
  final String? customerName;
  final String? orderNo;
  final String? receivedByName;
  final String? paidAmount; // decimal string
  final String? outstandingAmount; // decimal string

  factory Payment.fromJson(Map<String, dynamic> json) {
    return Payment(
      id: (json['id'] as num).toInt(),
      orderId: (json['order_id'] as num? ?? json['orderId'] as num? ?? 0).toInt(),
      customerId: (json['customer_id'] as num? ?? json['customerId'] as num? ?? 0).toInt(),
      amount: (json['amount'] ?? '0.00').toString(),
      method: (json['method'] ?? 'cash').toString(),
      reference: json['reference']?.toString(),
      receiptNo: json['receipt_no']?.toString(),
      receivedBy: (json['received_by'] as num? ?? json['receivedBy'] as num?)?.toInt(),
      receivedAt: json['received_at']?.toString() ?? json['receivedAt']?.toString(),
      customerName: json['customer_name']?.toString() ?? json['customerName']?.toString(),
      orderNo: json['order_no']?.toString() ?? json['orderNo']?.toString(),
      receivedByName: json['received_by_name']?.toString() ?? json['receivedByName']?.toString(),
      paidAmount: (json['paid_amount'] ?? json['paidAmount'])?.toString(),
      outstandingAmount: (json['outstanding_amount'] ?? json['outstandingAmount'])?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'order_id': orderId,
        'customer_id': customerId,
        'amount': amount,
        'method': method,
        'reference': reference,
        if (receiptNo != null) 'receipt_no': receiptNo,
        'received_by': receivedBy,
        'received_at': receivedAt,
        'customer_name': customerName,
        'order_no': orderNo,
        'received_by_name': receivedByName,
        if (paidAmount != null) 'paid_amount': paidAmount,
        if (outstandingAmount != null) 'outstanding_amount': outstandingAmount,
      };
}

class PaymentPaginatedResponse {
  const PaymentPaginatedResponse({
    required this.items,
    required this.page,
    required this.limit,
    required this.total,
  });

  final List<Payment> items;
  final int page;
  final int limit;
  final int total;
}
