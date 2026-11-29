// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/widgets/widgets.dart';
import '../../transfers/views/transfer_detail_view.dart';
import '../controllers/approval_list_controller.dart';
import '../models/approval.dart';
import 'approval_detail_view.dart';

class ApprovalInboxView extends GetView<ApprovalListController> {
  const ApprovalInboxView({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Approvals Inbox'),
          bottom: TabBar(
            tabs: [
              Obx(() => Tab(text: 'Pending (${controller.pendingApprovals.length})')),
              const Tab(text: 'History'),
            ],
          ),
        ),
        body: Obx(() {
          if (controller.isLoading.value) {
            return const Center(child: CircularProgressIndicator());
          }

          if (controller.errorMessage.value != null) {
            return ErrorState(
              message: controller.errorMessage.value!,
              onRetry: controller.refreshList,
            );
          }

          return TabBarView(
            children: [
              _buildApprovalList(context, controller.pendingApprovals, 'No Pending Approvals', 'You have no pending requests to review.'),
              _buildApprovalList(context, controller.historyApprovals, 'No Approval History', 'No past approval decisions found.'),
            ],
          );
        }),
      ),
    );
  }

  Widget _buildApprovalList(
    BuildContext context,
    List<Approval> items,
    String emptyTitle,
    String emptyMessage,
  ) {
    if (items.isEmpty) {
      return RefreshIndicator(
        onRefresh: controller.refreshList,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Container(
            constraints: BoxConstraints(minHeight: MediaQuery.of(context).size.height * 0.6),
            child: EmptyState(
              title: emptyTitle,
              message: emptyMessage,
              icon: Icons.verified_user_outlined,
            ),
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: controller.refreshList,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: items.length,
        separatorBuilder: (context, index) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final approval = items[index];
          final isStockTransfer = approval.type.toLowerCase() == 'stock_transfer';

          return AppCard(
            onTap: () async {
              await Get.to<void>(() => ApprovalDetailView(approvalId: approval.id));
              controller.refreshList();
            },
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    StatusChip(status: approval.type, label: approval.type.toUpperCase()),
                    StatusChip(status: approval.status),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  approval.description,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
                ),
                if (isStockTransfer) ...[
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      style: TextButton.styleFrom(
                        padding: EdgeInsets.zero,
                        minimumSize: const Size(0, 0),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      onPressed: () {
                        Get.to<void>(() => TransferDetailView(transferId: approval.referenceId));
                      },
                      icon: const Icon(Icons.local_shipping_outlined, size: 16),
                      label: const Text('View transfer'),
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                const Divider(height: 1),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Requester: ${approval.requesterName ?? 'User #${approval.requesterId}'}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Theme.of(context).colorScheme.outline,
                          ),
                    ),
                    Text(
                      _formatDate(approval.createdAt),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Theme.of(context).colorScheme.outline,
                          ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  String _formatDate(String isoString) {
    if (isoString.isEmpty) return '';
    try {
      final dt = DateTime.parse(isoString).toLocal();
      return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
    } catch (_) {
      return isoString;
    }
  }
}
