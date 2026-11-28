class Product {
  const Product({
    required this.id,
    required this.sku,
    required this.name,
    required this.unit,
    required this.unitPrice,
    required this.reorderLevel,
    this.isActive = true,
  });

  final int id;
  final String sku;
  final String name;
  final String unit;
  final String unitPrice; // decimal string
  final String reorderLevel; // decimal string
  final bool isActive;

  factory Product.fromJson(Map<String, dynamic> json) {
    return Product(
      id: (json['id'] as num).toInt(),
      sku: (json['sku'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      unit: (json['unit'] ?? 'tonne').toString(),
      unitPrice: (json['unit_price'] ?? json['unitPrice'] ?? '0.00').toString(),
      reorderLevel: (json['reorder_level'] ?? json['reorderLevel'] ?? '0.000').toString(),
      isActive: json['is_active'] ?? json['isActive'] ?? true,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'sku': sku,
        'name': name,
        'unit': unit,
        'unit_price': unitPrice,
        'reorder_level': reorderLevel,
        'is_active': isActive,
      };
}
