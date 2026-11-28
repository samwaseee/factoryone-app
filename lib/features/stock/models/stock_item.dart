class StockItem {
  const StockItem({
    required this.warehouseId,
    required this.warehouseName,
    required this.productId,
    required this.sku,
    required this.productName,
    required this.unit,
    required this.quantity,
    required this.reorderLevel,
    required this.lowStock,
    this.updatedAt,
  });

  final int warehouseId;
  final String warehouseName;
  final int productId;
  final String sku;
  final String productName;
  final String unit;
  final String quantity; // decimal string
  final String reorderLevel; // decimal string
  final bool lowStock;
  final String? updatedAt;

  factory StockItem.fromJson(Map<String, dynamic> json) {
    return StockItem(
      warehouseId: (json['warehouse_id'] as num? ?? json['warehouseId'] as num? ?? 0).toInt(),
      warehouseName: (json['warehouse_name'] ?? json['warehouseName'] ?? '').toString(),
      productId: (json['product_id'] as num? ?? json['productId'] as num? ?? 0).toInt(),
      sku: (json['sku'] ?? '').toString(),
      productName: (json['product_name'] ?? json['productName'] ?? '').toString(),
      unit: (json['unit'] ?? 'tonne').toString(),
      quantity: (json['quantity'] ?? '0.000').toString(),
      reorderLevel: (json['reorder_level'] ?? json['reorderLevel'] ?? '0.000').toString(),
      lowStock: json['low_stock'] ?? json['lowStock'] ?? false,
      updatedAt: json['updated_at']?.toString() ?? json['updatedAt']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'warehouse_id': warehouseId,
        'warehouse_name': warehouseName,
        'product_id': productId,
        'sku': sku,
        'product_name': productName,
        'unit': unit,
        'quantity': quantity,
        'reorder_level': reorderLevel,
        'low_stock': lowStock,
        'updated_at': updatedAt,
      };
}

class StockPaginatedResponse {
  const StockPaginatedResponse({
    required this.items,
    required this.page,
    required this.limit,
    required this.total,
  });

  final List<StockItem> items;
  final int page;
  final int limit;
  final int total;
}
