// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/widgets/widgets.dart';
import '../../orders/models/payment.dart';
import '../../orders/views/order_detail_view.dart';
import '../controllers/collections_controller.dart';

class CollectionsView extends GetView<CollectionsController> {
  const CollectionsView({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Collections & Payments'),
      ),
      body: Obx(() {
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
