// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../orders/models/payment.dart';
import '../../orders/views/order_detail_view.dart';
import '../controllers/collections_controller.dart';

class CollectionsView extends GetView<CollectionsController> {
  const CollectionsView({super.key});

  void _showFilterSheet(BuildContext context) {
    final fromController = TextEditingController(text: controller.filterFrom.value);
    final toController = TextEditingController(text: controller.filterTo.value);
    final customerController = TextEditingController(
      text: controller.filterCustomerId.value?.toString() ?? '',
    );

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) {
        return Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Filter Collections',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: fromController,
                decoration: const InputDecoration(
                  labelText: 'From Date (YYYY-MM-DD)',
                  prefixIcon: Icon(Icons.calendar_today_rounded),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: toController,
                decoration: const InputDecoration(
                  labelText: 'To Date (YYYY-MM-DD)',
                  prefixIcon: Icon(Icons.calendar_today_rounded),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: customerController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Customer ID',
                  prefixIcon: Icon(Icons.person_outline_rounded),
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        controller.clearFilters();
                        Navigator.pop(sheetContext);
                      },
                      child: const Text('Clear Filters'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: () {
                        final from = fromController.text.trim();
                        final to = toController.text.trim();
                        final custId = int.tryParse(customerController.text.trim());
                        controller.setFilters(
                          from: from.isNotEmpty ? from : null,
                          to: to.isNotEmpty ? to : null,
                          customerId: custId,
                        );
                        Navigator.pop(sheetContext);
                      },
                      child: const Text('Apply'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Collections & Payments'),
        actions: [
          Obx(() {
            final active = controller.filterCustomerId.value != null ||
                controller.filterOrderId.value != null ||
                (controller.filterFrom.value?.isNotEmpty ?? false) ||
                (controller.filterTo.value?.isNotEmpty ?? false);
            return Stack(
              alignment: Alignment.center,
              children: [
                IconButton(
                  icon: const Icon(Icons.filter_list_rounded),
                  tooltip: 'Filter Collections',
                  onPressed: () => _showFilterSheet(context),
                ),
                if (active)
                  Positioned(
                    right: 10,
                    top: 10,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: AppTheme.errorColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
              ],
            );
          }),
        ],
      ),
      body: Column(
        children: [
          // Active Filter Indicator bar
          Obx(() {
            final active = controller.filterCustomerId.value != null ||
                controller.filterOrderId.value != null ||
                (controller.filterFrom.value?.isNotEmpty ?? false) ||
                (controller.filterTo.value?.isNotEmpty ?? false);
            if (!active) return const SizedBox.shrink();
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              color: AppTheme.primaryLight,
              child: Row(
                children: [
                  const Icon(Icons.filter_alt_rounded, size: 16, color: AppTheme.primaryAccent),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Filters active',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.textPrimary),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: controller.clearFilters,
                    icon: const Icon(Icons.close_rounded, size: 16),
                    label: const Text('Clear'),
                    style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
                  ),
                ],
              ),
            );
          }),
          Expanded(
            child: Obx(() {
              return PagedList<Payment>(
                items: controller.payments,
                isLoading: controller.isLoading.value,
                isMoreLoading: controller.isMoreLoading.value,
                hasMore: controller.hasMore.value,
                errorMessage: controller.errorMessage.value,
                onRefresh: controller.refreshList,
                onLoadMore: controller.loadNextPage,
                onRetry: controller.refreshList,
                emptyTitle: 'No Payments Recorded',
                emptyMessage: 'There are no payment collections to display.',
                emptyIcon: Icons.payments_outlined,
                itemBuilder: (context, payment, index) {
                  return AppCard(
                    onTap: () => Get.to<void>(() => OrderDetailView(orderId: payment.orderId)),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              payment.orderNo ?? 'Order #${payment.orderId}',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: theme.colorScheme.primary,
                              ),
                            ),
                            StatusChip(status: payment.method),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          payment.customerName ?? 'Customer #${payment.customerId}',
                          style: theme.textTheme.bodyLarge?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (payment.reference != null && payment.reference!.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            'Ref: ${payment.reference}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                        if (payment.receiptNo?.isNotEmpty == true) ...[
                          const SizedBox(height: 4),
                          Text(
                            'Receipt: ${payment.receiptNo}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                        ],
                        if (payment.receivedByName != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            'Received by: ${payment.receivedByName}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.outline,
                            ),
                          ),
                        ],
                        const SizedBox(height: 12),
                        const Divider(height: 1),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              _formatDate(payment.receivedAt),
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.outline,
                              ),
                            ),
                            MoneyText(
                              amount: payment.amount,
                              fontSize: 16,
                              color: Colors.green.shade800,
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

  String _formatDate(String? isoString) {
    if (isoString == null || isoString.isEmpty) return '';
    try {
      final dt = DateTime.parse(isoString).toLocal();
      return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return isoString;
    }
  }
}
