class StockMovement {
  const StockMovement({
    required this.id,
    required this.warehouseId,
    required this.productId,
    required this.movementType,
    required this.quantityChange,
    required this.balanceAfter,
    this.referenceType,
    this.referenceId,
    this.note,
    this.createdBy,
    this.createdAt,
    this.warehouseName,
    this.sku,
    this.productName,
    this.unit,
  });

  final String id; // String (PostgreSQL BIGSERIAL)
  final int warehouseId;
  final int productId;
  final String movementType; // "stock_in", "order_allocation", etc.
  final String quantityChange; // decimal string
  final String balanceAfter; // decimal string
  final String? referenceType;
  final int? referenceId;
  final String? note;
  final int? createdBy;
  final String? createdAt;
  final String? warehouseName;
  final String? sku;
  final String? productName;
  final String? unit;

  factory StockMovement.fromJson(Map<String, dynamic> json) {
    return StockMovement(
      id: (json['id'] ?? '').toString(),
      warehouseId: (json['warehouse_id'] as num? ?? json['warehouseId'] as num? ?? 0).toInt(),
      productId: (json['product_id'] as num? ?? json['productId'] as num? ?? 0).toInt(),
      movementType: (json['movement_type'] ?? json['movementType'] ?? '').toString(),
      quantityChange: (json['quantity_change'] ?? json['quantityChange'] ?? '0.000').toString(),
      balanceAfter: (json['balance_after'] ?? json['balanceAfter'] ?? '0.000').toString(),
      referenceType: json['reference_type']?.toString(),
      referenceId: (json['reference_id'] as num?)?.toInt(),
      note: json['note']?.toString(),
      createdBy: (json['created_by'] as num?)?.toInt(),
      createdAt: json['created_at']?.toString(),
      warehouseName: json['warehouse_name']?.toString(),
      sku: json['sku']?.toString(),
      productName: json['product_name']?.toString(),
      unit: json['unit']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'warehouse_id': warehouseId,
        'product_id': productId,
        'movement_type': movementType,
        'quantity_change': quantityChange,
        'balance_after': balanceAfter,
        'reference_type': referenceType,
        'reference_id': referenceId,
        'note': note,
        'created_by': createdBy,
        'created_at': createdAt,
        'warehouse_name': warehouseName,
        'sku': sku,
        'product_name': productName,
        'unit': unit,
      };
}

class StockMovementPaginatedResponse {
  const StockMovementPaginatedResponse({
    required this.items,
    required this.page,
    required this.limit,
    required this.total,
  });

  final List<StockMovement> items;
  final int page;
  final int limit;
  final int total;
}
