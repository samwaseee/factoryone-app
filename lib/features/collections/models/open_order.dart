class OpenOrder {
  const OpenOrder({
    required this.id,
    required this.orderNo,
    required this.confirmedAt,
    required this.totalAmount,
    required this.paidAmount,
    required this.outstandingAmount,
  });

  final int id;
  final String orderNo;
  final String confirmedAt;
  final String totalAmount;
  final String paidAmount;
  final String outstandingAmount;

  factory OpenOrder.fromJson(Map<String, dynamic> json) {
    return OpenOrder(
      id: (json['id'] as num).toInt(),
      orderNo: (json['order_no'] ?? '').toString(),
      confirmedAt: (json['confirmed_at'] ?? '').toString(),
      totalAmount: (json['total_amount'] ?? '0.00').toString(),
      paidAmount: (json['paid_amount'] ?? '0.00').toString(),
      outstandingAmount: (json['outstanding_amount'] ?? '0.00').toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'order_no': orderNo,
        'confirmed_at': confirmedAt,
        'total_amount': totalAmount,
        'paid_amount': paidAmount,
        'outstanding_amount': outstandingAmount,
      };
}

class OpenOrdersResult {
  const OpenOrdersResult({
    required this.items,
    required this.totalOutstanding,
  });

  final List<OpenOrder> items;
  final String totalOutstanding;

  factory OpenOrdersResult.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'] as List? ?? [];
    final items = rawItems
        .whereType<Map<String, dynamic>>()
        .map((e) => OpenOrder.fromJson(e))
        .toList();
    return OpenOrdersResult(
      items: items,
      totalOutstanding: (json['total_outstanding'] ?? '0.00').toString(),
    );
  }
}
