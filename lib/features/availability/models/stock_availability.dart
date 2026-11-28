class StockAvailability {
  const StockAvailability({
    required this.warehouseId,
    required this.warehouseName,
    required this.productId,
    required this.sku,
    required this.productName,
    required this.unit,
    required this.unitPrice,
    required this.availableQuantity,
    required this.availabilityStatus,
  });

  final int warehouseId;
  final String warehouseName;
  final int productId;
  final String sku;
  final String productName;
  final String unit;
  final String unitPrice; // decimal string
  final String availableQuantity; // decimal string
  final String availabilityStatus; // in_stock, low, out_of_stock

  factory StockAvailability.fromJson(Map<String, dynamic> json) {
    return StockAvailability(
      warehouseId: (json['warehouse_id'] as num? ?? json['warehouseId'] as num? ?? 0).toInt(),
      warehouseName: (json['warehouse_name'] ?? json['warehouseName'] ?? '').toString(),
      productId: (json['product_id'] as num? ?? json['productId'] as num? ?? 0).toInt(),
      sku: (json['sku'] ?? '').toString(),
      productName: (json['product_name'] ?? json['productName'] ?? '').toString(),
      unit: (json['unit'] ?? 'tonne').toString(),
      unitPrice: (json['unit_price'] ?? json['unitPrice'] ?? '0.00').toString(),
      availableQuantity: (json['available_quantity'] ?? json['availableQuantity'] ?? '0.000').toString(),
      availabilityStatus: (json['availability_status'] ?? json['availabilityStatus'] ?? 'out_of_stock').toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'warehouse_id': warehouseId,
        'warehouse_name': warehouseName,
        'product_id': productId,
        'sku': sku,
        'product_name': productName,
        'unit': unit,
        'unit_price': unitPrice,
        'available_quantity': availableQuantity,
        'availability_status': availabilityStatus,
      };
}

class StockAvailabilityPaginatedResponse {
  const StockAvailabilityPaginatedResponse({
    required this.items,
    required this.page,
    required this.limit,
    required this.total,
  });

  final List<StockAvailability> items;
  final int page;
  final int limit;
  final int total;
}
