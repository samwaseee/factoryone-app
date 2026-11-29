class StockTransferItem {
  const StockTransferItem({
    required this.id,
    required this.transferId,
    required this.productId,
    required this.quantity,
    this.sku,
    this.productName,
    this.unit,
  });

  final int id;
  final int transferId;
  final int productId;
  final String quantity; // decimal string
  final String? sku;
  final String? productName;
  final String? unit;

  factory StockTransferItem.fromJson(Map<String, dynamic> json) {
    return StockTransferItem(
      id: (json['id'] as num? ?? 0).toInt(),
      transferId: (json['transfer_id'] as num? ?? json['transferId'] as num? ?? 0).toInt(),
      productId: (json['product_id'] as num? ?? json['productId'] as num? ?? 0).toInt(),
      quantity: (json['quantity'] ?? '0.000').toString(),
      sku: json['sku']?.toString(),
      productName: json['product_name']?.toString() ?? json['productName']?.toString(),
      unit: json['unit']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'transfer_id': transferId,
        'product_id': productId,
        'quantity': quantity,
        'sku': sku,
        'product_name': productName,
        'unit': unit,
      };
}
