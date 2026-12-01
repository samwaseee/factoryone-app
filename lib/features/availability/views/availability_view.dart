// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/constants/permissions.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/controllers/auth_controller.dart';
import '../../orders/models/sales_order.dart';
import '../../orders/views/create_order_view.dart';
import '../../orders/views/order_detail_view.dart';
import '../../stock/models/warehouse.dart';
import '../controllers/availability_controller.dart';
import '../models/stock_availability.dart';

class AvailabilityView extends GetView<AvailabilityController> {
  const AvailabilityView({super.key, this.createOrderBuilder});

  final Widget Function(StockAvailability item)? createOrderBuilder;

  bool _canCreateOrder() {
    final authController = Get.find<AuthController>();
    final role = authController.currentUser.value?.role;
    return role != null && Permissions.canCreateOrders(role);
  }

  Future<void> _openCreateOrder(StockAvailability item) async {
    final created = await Get.to<SalesOrder?>(
      () => createOrderBuilder?.call(item) ??
          CreateOrderView(
            initialWarehouse: Warehouse(
              id: item.warehouseId,
              name: item.warehouseName,
            ),
            initialAvailability: item,
          ),
    );
    if (created != null) {
      Get.to<void>(() => OrderDetailView(orderId: created.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Stock Availability'),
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
          Padding(
            padding: const EdgeInsets.all(16),
            child: SearchField(
              hintText: 'Search product by name or SKU...',
              onChanged: controller.onSearch,
            ),
          ),
          Expanded(
            child: Obx(() {
              return PagedList<StockAvailability>(
                items: controller.items,
                isLoading: controller.isLoading.value,
                isMoreLoading: controller.isMoreLoading.value,
                hasMore: controller.hasMore.value,
                errorMessage: controller.errorMessage.value,
                onRefresh: controller.refreshList,
                onLoadMore: controller.loadNextPage,
                onRetry: controller.refreshList,
                emptyTitle: 'No Stock Availability',
                emptyMessage: 'No products found matching the availability criteria.',
                emptyIcon: Icons.inventory_2_outlined,
                itemBuilder: (context, item, index) {
                  return AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: _getStatusColor(item.availabilityStatus).withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                Icons.inventory_outlined,
                                color: _getStatusColor(item.availabilityStatus),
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
                                          item.sku,
                                          style: theme.textTheme.labelSmall?.copyWith(
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      StatusChip(
                                        status: item.availabilityStatus,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    item.productName,
                                    style: theme.textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    item.warehouseName,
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
                            Expanded(
                              child: Wrap(
                                spacing: 12,
                                runSpacing: 4,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        'Unit Price: ',
                                        style: theme.textTheme.bodySmall?.copyWith(
                                          color: theme.colorScheme.outline,
                                        ),
                                      ),
                                      MoneyText(
                                        amount: item.unitPrice,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ],
                                  ),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        'Available: ',
                                        style: theme.textTheme.bodySmall?.copyWith(
                                          color: theme.colorScheme.outline,
                                        ),
                                      ),
                                      Text(
                                        '${item.availableQuantity} ${item.unit}',
                                        style: theme.textTheme.titleMedium?.copyWith(
                                          fontWeight: FontWeight.bold,
                                          color: _getStatusColor(item.availabilityStatus),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            if (_canCreateOrder())
                              IconButton(
                                tooltip: 'Create order',
                                icon: const Icon(Icons.add_shopping_cart_rounded),
                                onPressed: () => _openCreateOrder(item),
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
    );
  }

  Color _getStatusColor(String status) {
    switch (status.trim().toLowerCase()) {
      case 'in_stock':
      case 'instock':
        return Colors.green.shade800;
      case 'low':
        return Colors.amber.shade900;
      case 'out_of_stock':
      case 'outofstock':
      default:
        return Colors.red.shade700;
    }
  }
}
