// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/constants/permissions.dart';
import '../../../core/widgets/widgets.dart';
import '../../adjustments/views/adjust_stock_sheet.dart';
import '../../auth/controllers/auth_controller.dart';
import '../controllers/stock_controller.dart';
import '../models/stock_item.dart';
import '../models/warehouse.dart';
import 'receive_stock_sheet.dart';
import 'stock_movements_view.dart';

class StockView extends GetView<StockController> {
  const StockView({super.key});

  bool _canReceiveStock() {
    final authController = Get.find<AuthController>();
    final role = authController.currentUser.value?.role;
    return role != null && Permissions.canReceiveStock(role);
  }

  bool _canAdjustStock() {
    final authController = Get.find<AuthController>();
    final role = authController.currentUser.value?.role;
    return role != null && Permissions.canAdjustStock(role);
  }

  void _openReceiveStockSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => ReceiveStockSheet(
        warehouses: controller.warehouses,
        onSuccess: () {
          controller.refreshList();
        },
      ),
    );
  }

  void _openAdjustStockSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => AdjustStockSheet(
        warehouses: controller.warehouses,
        initialWarehouse: controller.selectedWarehouse.value,
        onSuccess: (newBalance) {
          controller.refreshList();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Stock Balances'),
        actions: [
          IconButton(
            icon: const Icon(Icons.history_rounded),
            tooltip: 'All Stock Movements',
            onPressed: () {
              Get.to<void>(() => const StockMovementsView());
            },
          ),
          if (_canAdjustStock())
            Tooltip(
              message: 'Adjust stock',
              child: TextButton.icon(
                key: const Key('adjust_stock_action'),
                onPressed: () => _openAdjustStockSheet(context),
                icon: const Icon(Icons.tune_rounded, size: 20),
                label: const Text('Adjust stock'),
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          // Warehouse Selector Header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            color: theme.colorScheme.surfaceContainerLow,
            child: Row(
              children: [
                Icon(
                  Icons.warehouse_outlined,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Obx(() {
                    final warehouseList = controller.warehouses;
                    final selected = controller.selectedWarehouse.value;

                    return DropdownButtonHideUnderline(
                      child: DropdownButton<Warehouse?>(
                        value: selected,
                        isExpanded: true,
                        hint: Text(
                          'All Warehouses',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        items: [
                          const DropdownMenuItem<Warehouse?>(
                            value: null,
                            child: Text('All Warehouses', style: TextStyle(fontWeight: FontWeight.bold)),
                          ),
                          ...warehouseList.map((w) {
                            return DropdownMenuItem<Warehouse?>(
                              value: w,
                              child: Text(w.name),
                            );
                          }),
                        ],
                        onChanged: controller.selectWarehouse,
                      ),
                    );
                  }),
                ),
              ],
            ),
          ),
          Expanded(
            child: Obx(() {
              return PagedList<StockItem>(
                items: controller.stockItems,
                isLoading: controller.isLoading.value,
                isMoreLoading: controller.isMoreLoading.value,
                hasMore: controller.hasMore.value,
                errorMessage: controller.errorMessage.value,
                onRefresh: controller.refreshList,
                onLoadMore: controller.loadNextPage,
                onRetry: controller.refreshList,
                emptyTitle: 'No Stock Items Found',
                emptyMessage: 'No stock items match the selected warehouse.',
                emptyIcon: Icons.inventory_2_outlined,
                itemBuilder: (context, stockItem, index) {
                  return AppCard(
                    onTap: () {
                      Get.to<void>(
                        () => StockMovementsView(
                          productId: stockItem.productId,
                          warehouseId: stockItem.warehouseId,
                          productName: stockItem.productName,
                          warehouseName: stockItem.warehouseName,
                        ),
                      );
                    },
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: stockItem.lowStock
                                    ? Colors.deepOrange.withValues(alpha: 0.15)
                                    : theme.colorScheme.primaryContainer,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                Icons.inventory_outlined,
                                color: stockItem.lowStock
                                    ? Colors.deepOrange
                                    : theme.colorScheme.onPrimaryContainer,
                                size: 24,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: theme.colorScheme.surfaceContainerHighest,
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          stockItem.sku,
                                          style: theme.textTheme.labelSmall?.copyWith(
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      if (stockItem.lowStock)
                                        const StatusChip(
                                          status: 'low_stock',
                                          label: 'Low Stock',
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    stockItem.productName,
                                    style: theme.textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    stockItem.warehouseName,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        const Divider(height: 1),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Text(
                                  'Reorder Level: ',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.outline,
                                  ),
                                ),
                                Text(
                                  '${stockItem.reorderLevel} ${stockItem.unit}',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                            Row(
                              children: [
                                Text(
                                  'In Stock: ',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.outline,
                                  ),
                                ),
                                Text(
                                  '${stockItem.quantity} ${stockItem.unit}',
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: stockItem.lowStock
                                        ? Colors.deepOrange
                                        : theme.colorScheme.primary,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              );
            }),
          ),
        ],
      ),
      floatingActionButton: _canReceiveStock()
          ? FloatingActionButton.extended(
              onPressed: () => _openReceiveStockSheet(context),
              icon: const Icon(Icons.add_box_outlined),
              label: const Text('Receive Stock'),
            )
          : null,
    );
  }
}
