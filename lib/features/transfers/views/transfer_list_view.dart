// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/constants/permissions.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/controllers/auth_controller.dart';
import '../controllers/transfer_list_controller.dart';
import '../models/stock_transfer.dart';
import 'create_transfer_view.dart';
import 'transfer_detail_view.dart';

class TransferListView extends GetView<TransferListController> {
  const TransferListView({super.key});

  bool _canRequestTransfer() {
    final authController = Get.find<AuthController>();
    final role = authController.currentUser.value?.role;
    return role != null && Permissions.canRequestTransfers(role);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Stock Transfers'),
      ),
      body: Column(
        children: [
          // Filter Chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Obx(() {
              final currentStatus = controller.selectedStatus.value;
              final filterOptions = [
                {'key': 'all', 'label': 'All Transfers'},
                {'key': 'pending', 'label': 'Pending'},
                {'key': 'approved', 'label': 'Approved'},
                {'key': 'rejected', 'label': 'Rejected'},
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
          ),
          Expanded(
            child: Obx(() {
              return PagedList<StockTransfer>(
                items: controller.transfers,
                isLoading: controller.isLoading.value,
                isMoreLoading: controller.isMoreLoading.value,
                hasMore: controller.hasMore.value,
                errorMessage: controller.errorMessage.value,
                onRefresh: controller.refreshList,
                onLoadMore: controller.loadNextPage,
                onRetry: controller.refreshList,
                emptyTitle: 'No Stock Transfers Found',
                emptyMessage: 'There are no stock transfers matching your selection.',
                emptyIcon: Icons.local_shipping_outlined,
                itemBuilder: (context, transfer, index) {
                  return AppCard(
                    onTap: () {
                      Get.to<void>(() => TransferDetailView(transferId: transfer.id));
                    },
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              transfer.transferNo,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: theme.colorScheme.primary,
                              ),
                            ),
                            StatusChip(status: transfer.status),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            const Icon(Icons.warehouse_outlined, size: 16),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                '${transfer.fromWarehouseName ?? 'Source #${transfer.fromWarehouseId}'} → ${transfer.toWarehouseName ?? 'Dest #${transfer.toWarehouseId}'}',
                                style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                              ),
                            ),
                          ],
                        ),
                        if (transfer.note != null && transfer.note!.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            'Note: ${transfer.note}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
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
                              _formatDate(transfer.createdAt),
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.outline,
                              ),
                            ),
                            Text(
                              'By: ${transfer.requesterName ?? 'User #${transfer.requestedBy}'}',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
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
      floatingActionButton: _canRequestTransfer()
          ? FloatingActionButton.extended(
              onPressed: () async {
                final created = await Get.to<StockTransfer?>(
                  () => const CreateTransferView(),
                );
                if (created != null) {
                  controller.refreshList();
                  Get.to<void>(() => TransferDetailView(transferId: created.id));
                }
              },
              icon: const Icon(Icons.add_road_rounded),
              label: const Text('Request Transfer'),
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
