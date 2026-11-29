class DashboardSales {
  const DashboardSales({
    required this.todayTotal,
    required this.monthTotal,
    required this.todayOrders,
    required this.monthOrders,
  });

  final String todayTotal;
  final String monthTotal;
  final int todayOrders;
  final int monthOrders;

  factory DashboardSales.fromJson(Map<String, dynamic> json) {
    return DashboardSales(
      todayTotal: (json['today_total'] ?? '0.00').toString(),
      monthTotal: (json['month_total'] ?? '0.00').toString(),
      todayOrders: (json['today_orders'] as num? ?? 0).toInt(),
      monthOrders: (json['month_orders'] as num? ?? 0).toInt(),
    );
  }
}

class DashboardCollections {
  const DashboardCollections({
    required this.todayTotal,
    required this.monthTotal,
  });

  final String todayTotal;
  final String monthTotal;

  factory DashboardCollections.fromJson(Map<String, dynamic> json) {
    return DashboardCollections(
      todayTotal: (json['today_total'] ?? '0.00').toString(),
      monthTotal: (json['month_total'] ?? '0.00').toString(),
    );
  }
}

class DashboardReceivables {
  const DashboardReceivables({
    required this.totalOutstanding,
    required this.customersWithDues,
  });

  final String totalOutstanding;
  final int customersWithDues;

  factory DashboardReceivables.fromJson(Map<String, dynamic> json) {
    return DashboardReceivables(
      totalOutstanding: (json['total_outstanding'] ?? '0.00').toString(),
      customersWithDues: (json['customers_with_dues'] as num? ?? 0).toInt(),
    );
  }
}

class DashboardLowStockItem {
  const DashboardLowStockItem({
    required this.warehouseId,
    required this.warehouseName,
    required this.productId,
    required this.sku,
    required this.productName,
    required this.quantity,
    required this.reorderLevel,
    required this.unit,
  });

  final int warehouseId;
  final String warehouseName;
  final int productId;
  final String sku;
  final String productName;
  final String quantity;
  final String reorderLevel;
  final String unit;

  factory DashboardLowStockItem.fromJson(Map<String, dynamic> json) {
    return DashboardLowStockItem(
      warehouseId: (json['warehouse_id'] as num? ?? 0).toInt(),
      warehouseName: (json['warehouse_name'] ?? '').toString(),
      productId: (json['product_id'] as num? ?? 0).toInt(),
      sku: (json['sku'] ?? '').toString(),
      productName: (json['product_name'] ?? '').toString(),
      quantity: (json['quantity'] ?? '0.000').toString(),
      reorderLevel: (json['reorder_level'] ?? '0.000').toString(),
      unit: (json['unit'] ?? 'tonne').toString(),
    );
  }
}

class DashboardInventory {
  const DashboardInventory({
    required this.lowStockCount,
    required this.lowStockItems,
  });

  final int lowStockCount;
  final List<DashboardLowStockItem> lowStockItems;

  factory DashboardInventory.fromJson(Map<String, dynamic> json) {
    final rawItems = json['low_stock_items'] as List? ?? [];
    return DashboardInventory(
      lowStockCount: (json['low_stock_count'] as num? ?? 0).toInt(),
      lowStockItems: rawItems
          .whereType<Map<String, dynamic>>()
          .map((e) => DashboardLowStockItem.fromJson(e))
          .toList(),
    );
  }
}

class DashboardTransfers {
  const DashboardTransfers({
    required this.pendingCount,
  });

  final int pendingCount;

  factory DashboardTransfers.fromJson(Map<String, dynamic> json) {
    return DashboardTransfers(
      pendingCount: (json['pending_count'] as num? ?? 0).toInt(),
    );
  }
}

class DashboardSummary {
  const DashboardSummary({
    this.asOf,
    this.sales,
    this.collections,
    this.receivables,
    this.inventory,
    this.transfers,
  });

  final String? asOf;
  final DashboardSales? sales;
  final DashboardCollections? collections;
  final DashboardReceivables? receivables;
  final DashboardInventory? inventory;
  final DashboardTransfers? transfers;

  factory DashboardSummary.fromJson(Map<String, dynamic> json) {
    return DashboardSummary(
      asOf: json['as_of']?.toString(),
      sales: json['sales'] is Map<String, dynamic>
          ? DashboardSales.fromJson(json['sales'] as Map<String, dynamic>)
          : null,
      collections: json['collections'] is Map<String, dynamic>
          ? DashboardCollections.fromJson(json['collections'] as Map<String, dynamic>)
          : null,
      receivables: json['receivables'] is Map<String, dynamic>
          ? DashboardReceivables.fromJson(json['receivables'] as Map<String, dynamic>)
          : null,
      inventory: json['inventory'] is Map<String, dynamic>
          ? DashboardInventory.fromJson(json['inventory'] as Map<String, dynamic>)
          : null,
      transfers: json['transfers'] is Map<String, dynamic>
          ? DashboardTransfers.fromJson(json['transfers'] as Map<String, dynamic>)
          : null,
    );
  }
}
