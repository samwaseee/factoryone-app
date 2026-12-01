// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../controllers/leave_controller.dart';
import '../models/leave_request.dart';
import 'submit_leave_sheet.dart';

class LeaveView extends GetView<LeaveController> {
  const LeaveView({super.key});

  void _promptCancel(BuildContext context, LeaveRequest leave) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancel Leave Request?'),
        content: Text('Are you sure you want to cancel your ${leave.formattedType.toLowerCase()} request for ${leave.fromDate} to ${leave.toDate}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Back'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppTheme.errorColor),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Cancel Request'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    final apiEx = await controller.cancelLeaveRequest(leave.id);
    if (apiEx != null) {
      Get.snackbar(
        'Cancellation Failed',
        apiEx.message,
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: AppTheme.errorColor,
        colorText: Colors.white,
      );
    } else {
      Get.snackbar(
        'Leave Cancelled',
        'Your leave request has been cancelled.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: AppTheme.successColor,
        colorText: Colors.white,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Leave Management'),
      ),
      body: Obx(() {
        if (controller.isLoading.value && controller.leaveRequests.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }

        if (controller.errorMessage.value != null && controller.leaveRequests.isEmpty) {
          return ErrorState(
            message: controller.errorMessage.value!,
            onRetry: controller.refreshList,
          );
        }

        if (controller.leaveRequests.isEmpty) {
          return RefreshIndicator(
            onRefresh: controller.refreshList,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: Container(
                constraints: BoxConstraints(
                  minHeight: MediaQuery.of(context).size.height * 0.7,
                ),
                child: EmptyState(
                  title: 'No Leave Requests',
                  message: 'You have not submitted any leave requests yet.',
                  icon: Icons.event_available_rounded,
                  actionLabel: 'Request Leave',
                  onAction: () => showSubmitLeaveSheet(context, controller: controller),
                ),
              ),
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: controller.refreshList,
          child: ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: controller.leaveRequests.length,
            separatorBuilder: (context, index) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final leave = controller.leaveRequests[index];
              final isPending = leave.status.toLowerCase() == 'pending';

              return AppCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: AppTheme.primaryLight,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Icon(
                                Icons.event_note_rounded,
                                size: 18,
                                color: theme.colorScheme.primary,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              leave.formattedType,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                          ],
                        ),
                        StatusChip(status: leave.status),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        const Icon(
                          Icons.date_range_rounded,
                          size: 16,
                          color: AppTheme.textSecondary,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '${leave.fromDate}  →  ${leave.toDate}',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                      ],
                    ),
                    if (leave.reason.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        'Reason: ${leave.reason}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppTheme.textSecondary,
                          height: 1.3,
                        ),
                      ),
                    ],
                    if (isPending) ...[
                      const SizedBox(height: 12),
                      const Divider(),
                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.centerRight,
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppTheme.errorColor,
                            side: const BorderSide(color: Color(0xFFFCA5A5)),
                            minimumSize: const Size(0, 36),
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          ),
                          onPressed: () => _promptCancel(context, leave),
                          icon: const Icon(Icons.cancel_outlined, size: 16),
                          label: const Text('Cancel Request', style: TextStyle(fontSize: 13)),
                        ),
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
        );
      }),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showSubmitLeaveSheet(context, controller: controller),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Request Leave'),
      ),
    );
  }
}
