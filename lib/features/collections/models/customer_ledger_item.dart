class CustomerLedgerItem {
  const CustomerLedgerItem({
    required this.occurredAt,
    required this.eventType,
    required this.eventId,
    this.reference,
    this.receiptNo,
    required this.amount,
    required this.balance,
  });

  final String occurredAt;
  final String eventType; // "order", "payment"
  final int eventId;
  final String? reference;
  final String? receiptNo;
  final String amount; // decimal string
  final String balance; // decimal string

  factory CustomerLedgerItem.fromJson(Map<String, dynamic> json) {
    return CustomerLedgerItem(
      occurredAt: (json['occurred_at'] ?? json['occurredAt'] ?? '').toString(),
      eventType: (json['event_type'] ?? json['eventType'] ?? '').toString(),
      eventId: (json['event_id'] as num? ?? json['eventId'] as num? ?? 0).toInt(),
      reference: json['reference']?.toString(),
      receiptNo: json['receipt_no']?.toString(),
      amount: (json['amount'] ?? '0.00').toString(),
      balance: (json['balance'] ?? '0.00').toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'occurred_at': occurredAt,
        'event_type': eventType,
        'event_id': eventId,
        'reference': reference,
        if (receiptNo != null) 'receipt_no': receiptNo,
        'amount': amount,
        'balance': balance,
      };
}

class CustomerLedgerPaginatedResponse {
  const CustomerLedgerPaginatedResponse({
    required this.items,
    required this.page,
    required this.limit,
    required this.total,
  });

  final List<CustomerLedgerItem> items;
  final int page;
  final int limit;
  final int total;
}
