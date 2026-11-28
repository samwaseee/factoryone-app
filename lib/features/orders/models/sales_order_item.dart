class SalesOrderItem {
  const SalesOrderItem({
    required this.id,
    required this.orderId,
    required this.productId,
    required this.quantity,
    required this.unitPrice,
    required this.lineTotal,
    this.sku,
    this.productName,
    this.unit,
  });

  final int id;
  final int orderId;
  final int productId;
  final String quantity; // decimal string e.g. "2.000"
  final String unitPrice; // decimal string e.g. "95000.00"
  final String lineTotal; // decimal string e.g. "190000.00"
  final String? sku;
  final String? productName;
  final String? unit;

  factory SalesOrderItem.fromJson(Map<String, dynamic> json) {
    return SalesOrderItem(
      id: (json['id'] as num? ?? 0).toInt(),
      orderId: (json['order_id'] as num? ?? json['orderId'] as num? ?? 0).toInt(),
      productId: (json['product_id'] as num? ?? json['productId'] as num? ?? 0).toInt(),
      quantity: (json['quantity'] ?? '0.000').toString(),
      unitPrice: (json['unit_price'] ?? json['unitPrice'] ?? '0.00').toString(),
      lineTotal: (json['line_total'] ?? json['lineTotal'] ?? '0.00').toString(),
      sku: json['sku']?.toString(),
      productName: json['product_name']?.toString() ?? json['productName']?.toString(),
      unit: json['unit']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'order_id': orderId,
        'product_id': productId,
        'quantity': quantity,
        'unit_price': unitPrice,
        'line_total': lineTotal,
        'sku': sku,
        'product_name': productName,
        'unit': unit,
      };
}
