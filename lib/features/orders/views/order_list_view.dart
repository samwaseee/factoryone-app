import 'package:decimal/decimal.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/constants/permissions.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/controllers/auth_controller.dart';
import '../controllers/order_list_controller.dart';
import '../models/sales_order.dart';
import 'create_order_view.dart';
import 'order_detail_view.dart';

class OrderListView extends GetView<OrderListController> {
  const OrderListView({super.key});

  static const bool _supportsServerSearch = true;

  bool _canCreateOrder() {
    final authController = Get.find<AuthController>();
    final role = authController.currentUser.value?.role;
    return role != null && Permissions.canCreateOrders(role);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Sales Orders'),
      ),
      body: Column(
        children: [
          // Search Field
          if (_supportsServerSearch) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: SearchField(
                hintText: 'Search order no or customer...',
                onChanged: (q) => controller.setSearchQuery(q),
              ),
            ),
          ],
          // Filter Chips & Unpaid chip
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Obx(() {
                  final currentStatus = controller.selectedStatus.value;
                  final filterOptions = [
                    {'key': 'all', 'label': 'All Orders'},
                    {'key': 'draft', 'label': 'Draft'},
                    {'key': 'confirmed', 'label': 'Confirmed'},
                    {'key': 'cancelled', 'label': 'Cancelled'},
                  ];

                  return Row(
                    children: filterOptions.map((opt) {
                      final isSelected = currentStatus == opt['key'];
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(opt['label']!),
                          selected: isSelected,
                          onSelected: (val) {
                            if (val) controller.filterByStatus(opt['key']!);
                          },
                        ),
                      );
                    }).toList(),
                  );
                }),
                const SizedBox(width: 4),
                Obx(() {
                  final isUnpaid = controller.isUnpaid.value;
                  return FilterChip(
                    label: const Text('Unpaid'),
                    selected: isUnpaid,
                    onSelected: (val) => controller.toggleUnpaid(val),
                  );
                }),
              ],
            ),
          ),
          Expanded(
            child: Obx(() {
              return PagedList<SalesOrder>(
                items: controller.orders,
                isLoading: controller.isLoading.value,
                isMoreLoading: controller.isMoreLoading.value,
                hasMore: controller.hasMore.value,
                errorMessage: controller.errorMessage.value,
                onRefresh: controller.refreshList,
                onLoadMore: controller.loadNextPage,
                onRetry: controller.refreshList,
                emptyTitle: 'No Orders Found',
                emptyMessage: 'There are no sales orders matching your selection.',
                emptyIcon: Icons.shopping_bag_outlined,
                itemBuilder: (context, order, index) {
                  final isConfirmed = order.status.toLowerCase() == 'confirmed';
                  final totalDec = Decimal.tryParse(order.totalAmount) ?? Decimal.zero;
                  final paidDec = Decimal.tryParse(order.paidAmount ?? '0.00') ?? Decimal.zero;
                  final outDec = Decimal.tryParse(order.outstandingAmount ?? order.totalAmount) ?? (totalDec - paidDec);

                  return AppCard(
                    onTap: () {
                      Get.to<void>(() => OrderDetailView(orderId: order.id));
                    },
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              order.orderNo,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: theme.colorScheme.primary,
                              ),
                            ),
                            StatusChip(status: order.status),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          order.customerName ?? 'Customer #${order.customerId}',
                          style: theme.textTheme.bodyLarge?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (order.warehouseName != null)
                          Text(
                            order.warehouseName!,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        const SizedBox(height: 12),
                        const Divider(height: 1),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _formatDate(order.createdAt),
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.outline,
                              ),
                            ),
                            if (isConfirmed)
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    'Total: ${formatMoneyString(order.totalAmount)}',
                                    style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
                                  ),
                                  Text(
                                    'Paid: ${formatMoneyString(order.paidAmount ?? '0.00')}',
                                    style: theme.textTheme.bodySmall?.copyWith(color: Colors.green.shade700),
                                  ),
                                  Text(
                                    'Outstanding: ${formatMoneyString(outDec.toStringAsFixed(2))}',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: outDec > Decimal.zero ? Colors.orange.shade800 : theme.colorScheme.outline,
                                    ),
                                  ),
                                ],
                              )
                            else
                              Text(
                                'Total: ${formatMoneyString(order.totalAmount)}',
                                style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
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
      floatingActionButton: _canCreateOrder()
          ? FloatingActionButton.extended(
              onPressed: () async {
                final created = await Get.to<SalesOrder?>(
                  () => const CreateOrderView(),
                );
                if (created != null) {
                  controller.refreshList();
                  Get.to<void>(() => OrderDetailView(orderId: created.id));
                }
              },
              icon: const Icon(Icons.add_shopping_cart_rounded),
              label: const Text('New Order'),
            )
          : null,
    );
  }

  String _formatDate(String isoString) {
    try {
      final dt = DateTime.parse(isoString).toLocal();
      return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
    } catch (_) {
      return isoString;
    }
  }
}
