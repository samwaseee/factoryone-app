// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/constants/app_roles.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/controllers/auth_controller.dart';
import '../controllers/user_list_controller.dart';
import '../models/admin_user.dart';

class UserListView extends GetView<UserListController> {
  const UserListView({super.key});

  static const List<AppRole> assignableRoles = [
    AppRole.sales_officer,
    AppRole.manager,
    AppRole.warehouse_officer,
    AppRole.hr_officer,
    AppRole.employee,
    AppRole.transporter,
  ];

  bool _isSelfOrAdmin(AdminUser targetUser) {
    final authController = Get.find<AuthController>();
    final currentUser = authController.currentUser.value;
    if (currentUser == null) return true;
    final currentUserId = int.tryParse(currentUser.id);
    if (currentUserId != null && currentUserId == targetUser.id) return true;
    if (targetUser.role == AppRole.admin) return true;
    return false;
  }

  void _showDetailSheet(BuildContext context, AdminUser user) {
    final isReadOnly = _isSelfOrAdmin(user);

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return _UserDetailSheet(
          user: user,
          isReadOnly: isReadOnly,
          controller: controller,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Users & Approvals'),
      ),
      body: Column(
        children: [
          // Search Field
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: SearchField(
              hintText: 'Search user by name, email or ID...',
              onChanged: controller.setSearchQuery,
            ),
          ),
          // Status Tabs
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Obx(() {
              final currentTab = controller.selectedTab.value;
              final tabs = [
                {'key': 'pending', 'label': 'Pending'},
                {'key': 'active', 'label': 'Active'},
                {'key': 'disabled', 'label': 'Disabled'},
                {'key': 'rejected', 'label': 'Rejected'},
              ];

              return Row(
                children: tabs.map((tab) {
                  final isSelected = currentTab == tab['key'];
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(tab['label']!),
                      selected: isSelected,
                      onSelected: (val) {
                        if (val) controller.changeTab(tab['key']!);
                      },
                    ),
                  );
                }).toList(),
              );
            }),
          ),
          Expanded(
            child: Obx(() {
              final currentTab = controller.selectedTab.value;
              String emptyTitle = 'No Users Found';
              String emptyMsg = 'No user accounts match your search.';

              if (currentTab == 'pending') {
                emptyTitle = 'No Pending Requests';
                emptyMsg = 'There are no user sign-up requests waiting for approval.';
              } else if (currentTab == 'active') {
                emptyTitle = 'No Active Users';
                emptyMsg = 'There are no active users in this view.';
              } else if (currentTab == 'disabled') {
                emptyTitle = 'No Disabled Users';
                emptyMsg = 'There are no disabled user accounts.';
              } else if (currentTab == 'rejected') {
                emptyTitle = 'No Rejected Requests';
                emptyMsg = 'There are no rejected sign-up requests.';
              }

              return PagedList<AdminUser>(
                items: controller.users,
                isLoading: controller.isLoading.value,
                isMoreLoading: controller.isMoreLoading.value,
                hasMore: controller.hasMore.value,
                errorMessage: controller.errorMessage.value,
                onRefresh: controller.refreshList,
                onLoadMore: controller.loadNextPage,
                onRetry: controller.refreshList,
                emptyTitle: emptyTitle,
                emptyMessage: emptyMsg,
                emptyIcon: Icons.people_outline_rounded,
                itemBuilder: (context, item, index) {
                  return AppCard(
                    onTap: () => _showDetailSheet(context, item),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                item.name,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.textPrimary,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (item.role != null)
                              _buildRoleBadge(item.role!)
                            else
                              StatusChip(status: item.status),
                          ],
                        ),
                        const SizedBox(height: 4),
                        if (item.employeeId != null && item.employeeId!.isNotEmpty)
                          Text(
                            'ID: ${item.employeeId}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                        Text(
                          item.email + (item.phone != null && item.phone!.isNotEmpty ? ' • ${item.phone}' : ''),
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: AppTheme.textSecondary,
                          ),
                        ),
                        if (item.signupNote != null && item.signupNote!.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            'Note: ${item.signupNote}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontStyle: FontStyle.italic,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        ],
                        const SizedBox(height: 8),
                        Text(
                          'Requested: ${_formatDate(item.createdAt)}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.outline,
                          ),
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

  Widget _buildRoleBadge(AppRole role) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: role.color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: role.color.withValues(alpha: 0.3)),
      ),
      child: Text(
        role.displayName,
        style: TextStyle(
          color: role.color,
          fontWeight: FontWeight.bold,
          fontSize: 11,
        ),
      ),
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

class _UserDetailSheet extends StatefulWidget {
  const _UserDetailSheet({
    required this.user,
    required this.isReadOnly,
    required this.controller,
  });

  final AdminUser user;
  final bool isReadOnly;
  final UserListController controller;

  @override
  State<_UserDetailSheet> createState() => _UserDetailSheetState();
}

class _UserDetailSheetState extends State<_UserDetailSheet> {
  AppRole? _selectedRole;

  @override
  void initState() {
    super.initState();
    _selectedRole = widget.user.role ?? AppRole.sales_officer;
  }

  void _confirmApprove() {
    if (_selectedRole == null) return;
    showDialog<void>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Approve User?'),
        content: Text(
          'Approve ${widget.user.name} with role "${_selectedRole!.displayName}"?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              Navigator.pop(dialogCtx);
              Navigator.pop(context);
              final err = await widget.controller.approveUser(
                widget.user.id,
                role: _selectedRole!.backendValue,
              );
              if (err == null) {
                Get.snackbar('Approved', '${widget.user.name} has been approved.');
              } else {
                Get.snackbar('Error', err.message, backgroundColor: AppTheme.errorContainer);
              }
            },
            child: const Text('Approve'),
          ),
        ],
      ),
    );
  }

  void _showRejectDialog() {
    final reasonController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    showDialog<void>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Reject Sign-Up Request'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Provide a reason for rejecting ${widget.user.name}:'),
              const SizedBox(height: 12),
              TextFormField(
                controller: reasonController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Rejection Reason (3-300 chars) *',
                ),
                validator: (val) {
                  if (val == null || val.trim().length < 3) {
                    return 'Reason must be at least 3 characters';
                  }
                  if (val.trim().length > 300) {
                    return 'Reason must not exceed 300 characters';
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppTheme.errorColor),
            onPressed: () async {
              if (formKey.currentState?.validate() ?? false) {
                final reason = reasonController.text.trim();
                Navigator.pop(dialogCtx);
                Navigator.pop(context);
                final err = await widget.controller.rejectUser(
                  widget.user.id,
                  reason: reason,
                );
                if (err == null) {
                  Get.snackbar('Rejected', 'Sign-up request has been rejected.');
                } else {
                  Get.snackbar('Error', err.message, backgroundColor: AppTheme.errorContainer);
                }
              }
            },
            child: const Text('Reject'),
          ),
        ],
      ),
    );
  }

  void _confirmDisable() {
    showDialog<void>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Disable User Account?'),
        content: Text('Are you sure you want to disable ${widget.user.name}? They will be unable to log in.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppTheme.errorColor),
            onPressed: () async {
              Navigator.pop(dialogCtx);
              Navigator.pop(context);
              final err = await widget.controller.updateUserStatus(
                widget.user.id,
                status: 'disabled',
              );
              if (err == null) {
                Get.snackbar('Disabled', 'User account has been disabled.');
              } else {
                Get.snackbar('Error', err.message, backgroundColor: AppTheme.errorContainer);
              }
            },
            child: const Text('Disable'),
          ),
        ],
      ),
    );
  }

  void _confirmEnable() {
    showDialog<void>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Enable User Account?'),
        content: Text('Re-enable account for ${widget.user.name}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              Navigator.pop(dialogCtx);
              Navigator.pop(context);
              final err = await widget.controller.updateUserStatus(
                widget.user.id,
                status: 'active',
              );
              if (err == null) {
                Get.snackbar('Enabled', 'User account has been re-enabled.');
              } else {
                Get.snackbar('Error', err.message, backgroundColor: AppTheme.errorContainer);
              }
            },
            child: const Text('Enable'),
          ),
        ],
      ),
    );
  }

  void _confirmChangeRole() {
    if (_selectedRole == null) return;
    showDialog<void>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Change User Role?'),
        content: Text('Change ${widget.user.name}\'s role to "${_selectedRole!.displayName}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              Navigator.pop(dialogCtx);
              Navigator.pop(context);
              final err = await widget.controller.updateUserRole(
                widget.user.id,
                role: _selectedRole!.backendValue,
              );
              if (err == null) {
                Get.snackbar('Role Updated', 'User role updated to ${_selectedRole!.displayName}.');
              } else {
                Get.snackbar('Error', err.message, backgroundColor: AppTheme.errorContainer);
              }
            },
            child: const Text('Update Role'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.user;
    final isPending = user.status == 'pending';
    final isActive = user.status == 'active';
    final isDisabled = user.status == 'disabled';

    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              user.name,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            if (user.employeeId != null && user.employeeId!.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text('Employee ID: ${user.employeeId}', style: const TextStyle(color: AppTheme.primaryAccent, fontWeight: FontWeight.bold)),
            ],
            const SizedBox(height: 8),
            Text('Email: ${user.email}'),
            if (user.phone != null && user.phone!.isNotEmpty) Text('Phone: ${user.phone}'),
            if (user.signupNote != null && user.signupNote!.isNotEmpty) Text('Note: ${user.signupNote}'),
            if (user.rejectionReason != null && user.rejectionReason!.isNotEmpty) Text('Rejection Reason: ${user.rejectionReason}', style: const TextStyle(color: AppTheme.errorColor)),
            const SizedBox(height: 16),

            if (widget.isReadOnly) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.borderColor.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Text(
                  'View-only (Self or Admin account)',
                  style: TextStyle(color: AppTheme.textSecondary, fontStyle: FontStyle.italic),
                  textAlign: TextAlign.center,
                ),
              ),
            ] else ...[
              Obx(() {
                final isActionLoading = widget.controller.isActionLoading.value;

                if (isPending) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text('Select Assignable Role *', style: TextStyle(fontWeight: FontWeight.bold)),
                      const SizedBox(height: 6),
                      DropdownButtonFormField<AppRole>(
                        value: _selectedRole,
                        decoration: const InputDecoration(
                          contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        ),
                        items: UserListView.assignableRoles.map((role) {
                          return DropdownMenuItem(
                            value: role,
                            child: Text(role.displayName),
                          );
                        }).toList(),
                        onChanged: (val) => setState(() => _selectedRole = val),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              style: OutlinedButton.styleFrom(foregroundColor: AppTheme.errorColor),
                              onPressed: isActionLoading ? null : _showRejectDialog,
                              child: const Text('Reject'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: FilledButton(
                              onPressed: isActionLoading ? null : _confirmApprove,
                              child: const Text('Approve'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  );
                } else if (isActive) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text('Change User Role', style: TextStyle(fontWeight: FontWeight.bold)),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<AppRole>(
                              value: _selectedRole,
                              decoration: const InputDecoration(
                                contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                              ),
                              items: UserListView.assignableRoles.map((role) {
                                return DropdownMenuItem(
                                  value: role,
                                  child: Text(role.displayName),
                                );
                              }).toList(),
                              onChanged: (val) => setState(() => _selectedRole = val),
                            ),
                          ),
                          const SizedBox(width: 8),
                          FilledButton(
                            onPressed: isActionLoading ? null : _confirmChangeRole,
                            child: const Text('Update'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(foregroundColor: AppTheme.errorColor),
                        onPressed: isActionLoading ? null : _confirmDisable,
                        icon: const Icon(Icons.block_rounded),
                        label: const Text('Disable Account'),
                      ),
                    ],
                  );
                } else if (isDisabled) {
                  return FilledButton.icon(
                    onPressed: isActionLoading ? null : _confirmEnable,
                    icon: const Icon(Icons.check_circle_outline_rounded),
                    label: const Text('Re-Enable Account'),
                  );
                }
                return const SizedBox.shrink();
              }),
            ],
          ],
        ),
      ),
    );
  }
}
