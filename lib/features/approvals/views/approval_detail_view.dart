// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/constants/permissions.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/controllers/auth_controller.dart';
import '../../transfers/views/transfer_detail_view.dart';
import '../controllers/approval_detail_controller.dart';
import '../controllers/approval_list_controller.dart';

class ApprovalDetailView extends StatefulWidget {
  const ApprovalDetailView({
    super.key,
    required this.approvalId,
  });

  final int approvalId;

  @override
  State<ApprovalDetailView> createState() => _ApprovalDetailViewState();
}

class _ApprovalDetailViewState extends State<ApprovalDetailView> {
  late final ApprovalDetailController controller;

  @override
  void initState() {
    super.initState();
    controller = Get.put(ApprovalDetailController());
    controller.fetchApprovalDetails(widget.approvalId);
  }

  bool _canDecide(int? approverId, int requesterId, String status) {
    final authController = Get.find<AuthController>();
    final user = authController.currentUser.value;
    if (user == null) return false;
    if (status.toLowerCase() != 'pending') return false;
    if (!Permissions.canDecideApprovals(user.role)) return false;

    final userId = int.tryParse(user.id);
    final isAdmin = user.role.backendValue.toLowerCase() == 'admin';

    // Must not be the requester
    if (userId != null && userId == requesterId) return false;

    // Must be admin OR assigned approver
    if (isAdmin) return true;
    if (approverId != null && userId == approverId) return true;

    return false;
  }

  void _promptDecision(String decision) async {
    final commentController = TextEditingController();
    final isReject = decision.toLowerCase() == 'rejected';

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(isReject ? 'Reject Approval?' : 'Approve Request?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(isReject ? 'Please provide a reason for rejection (required):' : 'Add an optional comment:'),
            const SizedBox(height: 12),
            TextField(
              controller: commentController,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: isReject ? 'Rejection Reason *' : 'Comment (Optional)',
                border: const OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: isReject ? Colors.red : Colors.green.shade800,
            ),
            onPressed: () {
              if (isReject && commentController.text.trim().isEmpty) {
                Get.snackbar('Comment Required', 'Rejection reason is required.',
                    snackPosition: SnackPosition.BOTTOM, backgroundColor: Colors.red, colorText: Colors.white);
                return;
              }
              Navigator.pop(context, true);
            },
            child: Text(isReject ? 'Reject' : 'Approve'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    final apiEx = await controller.decide(
      decision: isReject ? 'rejected' : 'approved',
      comment: commentController.text.trim(),
    );

    if (apiEx != null && mounted) {
      _handleConflictError(apiEx);
    } else if (Get.isRegistered<ApprovalListController>()) {
      Get.find<ApprovalListController>().refreshList();
    }
  }

  void _handleConflictError(ApiException apiEx) {
    final data = apiEx.data;

    if (data is Map<String, dynamic> && data.containsKey('shortages')) {
      final rawShortages = data['shortages'] as List? ?? [];
      final shortages = rawShortages.whereType<Map<String, dynamic>>().toList();

      showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.inventory_2_outlined, color: Colors.orange),
              SizedBox(width: 8),
              Text('Insufficient Stock / Shortages'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${apiEx.message}\n\nNote: The approval request remains pending.'),
              const SizedBox(height: 12),
              ...shortages.map((s) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text(
                    '• ${s['product_name'] ?? 'Product #${s['product_id']}'}: Requested ${s['requested']}, Available ${s['available']}',
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                  ),
                );
              }),
            ],
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('OK'),
            ),
          ],
        ),
      );
      return;
    }

    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Decision Failed'),
        content: Text(apiEx.message),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Approval Details'),
      ),
      body: Obx(() {
        if (controller.isLoading.value) {
          return const Center(child: CircularProgressIndicator());
        }

        if (controller.errorMessage.value != null) {
          return ErrorState(
            message: controller.errorMessage.value!,
            onRetry: () => controller.fetchApprovalDetails(widget.approvalId),
          );
        }

        final approval = controller.approval.value;
        if (approval == null) {
          return const EmptyState(
            title: 'Approval Not Found',
            message: 'Approval details could not be retrieved.',
          );
        }

        final canDecide = _canDecide(approval.approverId, approval.requesterId, approval.status);
        final isStockTransfer = approval.type.toLowerCase() == 'stock_transfer';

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
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          StatusChip(status: approval.type, label: approval.type.toUpperCase()),
                          StatusChip(status: approval.status),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        approval.description,
                        style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      if (isStockTransfer) ...[
                        const SizedBox(height: 10),
                        OutlinedButton.icon(
                          onPressed: () {
                            Get.to<void>(() => TransferDetailView(transferId: approval.referenceId));
                          },
                          icon: const Icon(Icons.local_shipping_outlined, size: 16),
                          label: const Text('View transfer'),
                        ),
                      ],
                      const SizedBox(height: 12),
                      const Divider(),
                      const SizedBox(height: 8),
                      Text(
                        'Requester: ${approval.requesterName ?? 'User #${approval.requesterId}'}',
                        style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                      ),
                      if (approval.approverName != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          'Assigned Approver: ${approval.approverName}',
                          style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                        ),
                      ],
                      const SizedBox(height: 4),
                      Text(
                        'Created At: ${_formatDate(approval.createdAt)}',
                        style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline),
                      ),
                      if (approval.decidedAt != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          'Decided At: ${_formatDate(approval.decidedAt!)}',
                          style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline),
                        ),
                      ],
                      if (approval.comment != null && approval.comment!.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          'Comment: ${approval.comment}',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontStyle: FontStyle.italic,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // History Timeline
                Text(
                  'Approval History Timeline',
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                if (approval.history != null && approval.history!.isNotEmpty)
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: approval.history!.length,
                    separatorBuilder: (context, index) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final h = approval.history![index];
                      return AppCard(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  h.action.toUpperCase(),
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: theme.colorScheme.primary,
                                  ),
                                ),
                                Text(
                                  _formatDate(h.createdAt),
                                  style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Actor: ${h.actorName}',
                              style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
                            ),
                            if (h.comment != null && h.comment!.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                '"${h.comment}"',
                                style: theme.textTheme.bodySmall?.copyWith(fontStyle: FontStyle.italic),
                              ),
                            ],
                          ],
                        ),
                      );
                    },
                  )
                else
                  const EmptyState(
                    title: 'No History',
                    message: 'No history records found for this approval.',
                  ),

                const SizedBox(height: 28),

                if (canDecide)
                  Obx(() {
                    final isBusy = controller.isActionLoading.value;
                    if (isBusy) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    return Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
                            onPressed: () => _promptDecision('rejected'),
                            icon: const Icon(Icons.close_rounded),
                            label: const Text('Reject'),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(backgroundColor: Colors.green.shade800),
                            onPressed: () => _promptDecision('approved'),
                            icon: const Icon(Icons.check_rounded),
                            label: const Text('Approve'),
                          ),
                        ),
                      ],
                    );
                  }),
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
