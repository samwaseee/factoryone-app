// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/constants/permissions.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/controllers/auth_controller.dart';
import '../../approvals/views/approval_detail_view.dart';
import '../controllers/transfer_detail_controller.dart';
import '../controllers/transfer_list_controller.dart';
import '../models/stock_transfer.dart';

class TransferDetailView extends StatefulWidget {
  const TransferDetailView({
    super.key,
    required this.transferId,
  });

  final int transferId;

  @override
  State<TransferDetailView> createState() => _TransferDetailViewState();
}

class _TransferDetailViewState extends State<TransferDetailView> {
  late final TransferDetailController controller;

  @override
  void initState() {
    super.initState();
    controller = Get.put(TransferDetailController());
    controller.fetchTransferDetails(widget.transferId);
  }

  bool _canCancel(StockTransfer transfer) {
    final authController = Get.find<AuthController>();
    final user = authController.currentUser.value;
    if (user == null) return false;
    return Permissions.canCancelTransfer(user.id, transfer.requestedBy, transfer.status);
  }

  bool _canReview(StockTransfer transfer) {
    final authController = Get.find<AuthController>();
    final user = authController.currentUser.value;
    if (user == null) return false;
    return Permissions.canReviewApproval(user.role, transfer.approvalId, transfer.status);
  }

  void _cancelTransfer() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancel Stock Transfer?'),
        content: const Text('Are you sure you want to cancel this pending transfer request?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Back')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Cancel Request'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    final apiEx = await controller.cancelTransfer();
    if (apiEx != null && mounted) {
      showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Action Failed'),
          content: Text(apiEx.message),
          actions: [
            FilledButton(onPressed: () => Navigator.pop(context), child: const Text('OK')),
          ],
        ),
      );
    } else if (Get.isRegistered<TransferListController>()) {
      Get.find<TransferListController>().refreshList();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Stock Transfer Details'),
      ),
      body: Obx(() {
        if (controller.isLoading.value) {
          return const Center(child: CircularProgressIndicator());
        }

        if (controller.errorMessage.value != null) {
          return ErrorState(
            message: controller.errorMessage.value!,
            onRetry: () => controller.fetchTransferDetails(widget.transferId),
          );
        }

        final transfer = controller.transfer.value;
        if (transfer == null) {
          return const EmptyState(
            title: 'Transfer Not Found',
            message: 'Stock transfer details could not be retrieved.',
          );
        }

        final isPending = transfer.status.toLowerCase() == 'pending';
        final canCancel = _canCancel(transfer);
        final canReview = _canReview(transfer);

        return RefreshIndicator(
          onRefresh: controller.refreshDetails,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header Card
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            transfer.transferNo,
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                          StatusChip(status: transfer.status),
                        ],
                      ),
                      const SizedBox(height: 12),
                      const Divider(),
                      const SizedBox(height: 8),
                      Text(
                        'From: ${transfer.fromWarehouseName ?? 'Warehouse #${transfer.fromWarehouseId}'}',
                        style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'To: ${transfer.toWarehouseName ?? 'Warehouse #${transfer.toWarehouseId}'}',
                        style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Requested by: ${transfer.requesterName ?? 'User #${transfer.requestedBy}'} on ${_formatDate(transfer.createdAt)}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      if (transfer.note != null && transfer.note!.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          'Note: ${transfer.note}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontStyle: FontStyle.italic,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                      if (canReview && isPending) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: Colors.orange.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Row(
                            children: [
                              Icon(Icons.info_outline_rounded, size: 16, color: Colors.orange),
                              SizedBox(width: 8),
                              Text(
                                'Waiting for your decision',
                                style: TextStyle(color: Colors.orange, fontWeight: FontWeight.bold, fontSize: 13),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // Approval Summary Section (if decided or in approval object)
                if (transfer.approval != null || transfer.status.toLowerCase() != 'pending') ...[
                  Text(
                    'Approval Summary',
                    style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  AppCard(
                    backgroundColor: theme.colorScheme.surfaceContainerHigh,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Approver: ${transfer.approval?.approverName ?? transfer.approverName ?? 'Assigned Manager'}',
                              style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.bold),
                            ),
                            StatusChip(status: transfer.approval?.status ?? transfer.status),
                          ],
                        ),
                        if (transfer.approval?.decidedAt != null || transfer.decidedAt != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            'Decided at: ${_formatDate(transfer.approval?.decidedAt ?? transfer.decidedAt!)}',
                            style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline),
                          ),
                        ],
                        if (transfer.approval?.comment != null && transfer.approval!.comment!.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text(
                            'Comment: ${transfer.approval!.comment}',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontStyle: FontStyle.italic,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                ],

                // Transfer Line Items
                Text(
                  'Transfer Items',
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                if (transfer.items != null && transfer.items!.isNotEmpty)
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: transfer.items!.length,
                    separatorBuilder: (context, index) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final item = transfer.items![index];
                      return AppCard(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.productName ?? 'Product #${item.productId}',
                                    style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
                                  ),
                                  if (item.sku != null)
                                    Text(
                                      'SKU: ${item.sku}',
                                      style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline),
                                    ),
                                ],
                              ),
                            ),
                            Text(
                              '${item.quantity} ${item.unit ?? 'tonne'}',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: theme.colorScheme.primary,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  )
                else
                  const EmptyState(
                    title: 'No Items',
                    message: 'This transfer has no line items.',
                  ),

                const SizedBox(height: 24),

                if (canReview && isPending && transfer.approvalId != null) ...[
                  FilledButton.icon(
                    style: FilledButton.styleFrom(backgroundColor: theme.colorScheme.primary),
                    onPressed: () async {
                      await Get.to<void>(() => ApprovalDetailView(approvalId: transfer.approvalId!));
                      controller.fetchTransferDetails(widget.transferId);
                      if (Get.isRegistered<TransferListController>()) {
                        Get.find<TransferListController>().refreshList();
                      }
                    },
                    icon: const Icon(Icons.rate_review_outlined),
                    label: const Text('Review approval'),
                  ),
                  const SizedBox(height: 12),
                ],

                if (canCancel)
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
                      onPressed: _cancelTransfer,
                      icon: const Icon(Icons.cancel_outlined),
                      label: const Text('Cancel Transfer Request'),
                    ),
                  ),
              ],
            ),
          ),
        );
      }),
    );
  }

  String _formatDate(String isoString) {
    if (isoString.isEmpty) return '';
    try {
      final dt = DateTime.parse(isoString).toLocal();
      return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return isoString;
    }
  }
}
