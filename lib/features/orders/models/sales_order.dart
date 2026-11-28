import 'payment.dart';
import 'sales_order_item.dart';

class SalesOrder {
  const SalesOrder({
    required this.id,
    required this.orderNo,
    required this.customerId,
    required this.warehouseId,
    required this.status,
    required this.totalAmount,
    this.note,
    required this.createdBy,
    required this.createdAt,
    this.confirmedAt,
    this.cancelledAt,
    this.customerName,
    this.warehouseName,
    this.paidAmount,
    this.outstandingAmount,
    this.items,
    this.payments,
  });

  final int id;
  final String orderNo;
  final int customerId;
  final int warehouseId;
  final String status; // draft, confirmed, cancelled
  final String totalAmount; // decimal string e.g. "190000.00"
  final String? note;
  final int createdBy;
  final String createdAt;
  final String? confirmedAt;
  final String? cancelledAt;
  final String? customerName;
  final String? warehouseName;
  final String? paidAmount; // decimal string
  final String? outstandingAmount; // decimal string
  final List<SalesOrderItem>? items;
  final List<Payment>? payments;

  factory SalesOrder.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'] as List?;
    final rawPayments = json['payments'] as List?;

    return SalesOrder(
      id: (json['id'] as num).toInt(),
      orderNo: (json['order_no'] ?? json['orderNo'] ?? '').toString(),
      customerId: (json['customer_id'] as num? ?? json['customerId'] as num? ?? 0).toInt(),
      warehouseId: (json['warehouse_id'] as num? ?? json['warehouseId'] as num? ?? 0).toInt(),
      status: (json['status'] ?? 'draft').toString(),
      totalAmount: (json['total_amount'] ?? json['totalAmount'] ?? '0.00').toString(),
      note: json['note']?.toString(),
      createdBy: (json['created_by'] as num? ?? json['createdBy'] as num? ?? 0).toInt(),
      createdAt: (json['created_at'] ?? json['createdAt'] ?? '').toString(),
      confirmedAt: json['confirmed_at']?.toString() ?? json['confirmedAt']?.toString(),
      cancelledAt: json['cancelled_at']?.toString() ?? json['cancelledAt']?.toString(),
      customerName: json['customer_name']?.toString() ?? json['customerName']?.toString(),
      warehouseName: json['warehouse_name']?.toString() ?? json['warehouseName']?.toString(),
      paidAmount: json['paid_amount']?.toString() ?? json['paidAmount']?.toString(),
      outstandingAmount: json['outstanding_amount']?.toString() ?? json['outstandingAmount']?.toString(),
      items: rawItems
          ?.whereType<Map<String, dynamic>>()
          .map((e) => SalesOrderItem.fromJson(e))
          .toList(),
      payments: rawPayments
          ?.whereType<Map<String, dynamic>>()
          .map((e) => Payment.fromJson(e))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'order_no': orderNo,
        'customer_id': customerId,
        'warehouse_id': warehouseId,
        'status': status,
        'total_amount': totalAmount,
        'note': note,
        'created_by': createdBy,
        'created_at': createdAt,
        'confirmed_at': confirmedAt,
        'cancelled_at': cancelledAt,
        'customer_name': customerName,
        'warehouse_name': warehouseName,
        'paid_amount': paidAmount,
        'outstanding_amount': outstandingAmount,
        if (items != null) 'items': items!.map((e) => e.toJson()).toList(),
        if (payments != null) 'payments': payments!.map((e) => e.toJson()).toList(),
      };
}

class SalesOrderPaginatedResponse {
  const SalesOrderPaginatedResponse({
    required this.items,
    required this.page,
    required this.limit,
    required this.total,
  });

  final List<SalesOrder> items;
  final int page;
  final int limit;
  final int total;
}
