// ignore_for_file: deprecated_member_use
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app_routes.dart';
import '../../../core/constants/app_roles.dart';
import '../../../core/constants/permissions.dart';
import '../../../core/constants/role_modules.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../audit/models/audit_log.dart';
import '../../notifications/controllers/notification_controller.dart';
import '../../orders/models/sales_order.dart';
import '../../orders/views/create_order_view.dart';
import '../../orders/views/order_detail_view.dart';
import '../controllers/dashboard_controller.dart';
import '../models/admin_overview.dart';

class DashboardView extends GetView<DashboardController> {
  const DashboardView({
    super.key,
    this.createOrderBuilder,
    this.orderDetailBuilder,
  });

  /// Optional builders used by tests to simulate the order flows without
  /// making network calls.
  final Widget Function()? createOrderBuilder;
  final Widget Function(int orderId)? orderDetailBuilder;

  Future<void> _openNewOrder() async {
    final created = await Get.to<SalesOrder?>(
      createOrderBuilder ?? () => const CreateOrderView(),
    );
    if (created == null) return;

    await controller.refreshDashboard();
    await Get.to<void>(
      () => orderDetailBuilder?.call(created.id) ??
          OrderDetailView(orderId: created.id),
    );
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Logout?'),
        content: const Text('Are you sure you want to log out?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Logout'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await controller.authController.logout();
    }
  }

  static String _formatRelativeTime(String isoString) {
    if (isoString.isEmpty) return '';
    try {
      final dt = DateTime.parse(isoString).toLocal();
      final now = DateTime.now();
      final diff = now.difference(dt);

      if (diff.inSeconds < 60) {
        return 'Just now';
      } else if (diff.inMinutes < 60) {
        final mins = diff.inMinutes;
        return '$mins min ago';
      } else if (diff.inHours < 24) {
        final hrs = diff.inHours;
        return '$hrs hr${hrs == 1 ? '' : 's'} ago';
      } else if (diff.inDays == 1) {
        return 'Yesterday';
      } else if (diff.inDays < 7) {
        return '${diff.inDays} days ago';
      } else {
        return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
      }
    } catch (_) {
      return isoString;
    }
  }

  static String _resolveActorText(String action, String? actorName, String? actorEmployeeId) {
    final act = action.toLowerCase();
    if (act == 'auth.login_failed') {
      return 'Unknown user';
    }
    if (act == 'user.register') {
      return 'New applicant';
    }
    if (act == 'auth.login') {
      if (actorName != null && actorName.trim().isNotEmpty) {
        final empId = (actorEmployeeId != null && actorEmployeeId.trim().isNotEmpty) ? ' ($actorEmployeeId)' : '';
        return '$actorName$empId';
      }
      return 'User';
    }

    if (actorName != null && actorName.trim().isNotEmpty) {
      final empId = (actorEmployeeId != null && actorEmployeeId.trim().isNotEmpty) ? ' ($actorEmployeeId)' : '';
      return '$actorName$empId';
    }

    return 'System';
  }

  static void _onRecentAuditTap(String action) {
    final act = action.toLowerCase().trim();
    if (act == 'user.register') {
      Get.toNamed<void>(AppRoutes.users, arguments: {'tab': 'pending'});
    } else if (act == 'user.reject') {
      Get.toNamed<void>(AppRoutes.users, arguments: {'tab': 'rejected'});
    } else if (act == 'user.disable') {
      Get.toNamed<void>(AppRoutes.users, arguments: {'tab': 'disabled'});
    } else if (act == 'user.approve' || act == 'user.update_role' || act == 'user.enable') {
      Get.toNamed<void>(AppRoutes.users, arguments: {'tab': 'active'});
    } else if (act == 'auth.login' || act == 'auth.login_failed') {
      Get.toNamed<void>(AppRoutes.audit, arguments: {'action': action});
    } else {
      Get.toNamed<void>(AppRoutes.audit);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Obx(() {
      if (!Get.isRegistered<DashboardController>()) {
        return const SizedBox.shrink();
      }
      final user = controller.currentUser;
      final role = controller.currentRole;
      final modules = controller.accessibleModules;
      final unreadCount = Get.isRegistered<NotificationController>()
          ? Get.find<NotificationController>().unreadCount.value
          : 0;
      final isAdmin = role == AppRole.admin;

      return Scaffold(
        backgroundColor: AppTheme.backgroundColor,
        appBar: AppBar(
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'FactoryOne',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
              ),
              if (user != null)
                Text(
                  user.email,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppTheme.textSecondary,
                    fontSize: 11,
                  ),
                ),
            ],
          ),
          actions: [
            // Notifications Bell with Badge
            Stack(
              alignment: Alignment.center,
              children: [
                IconButton(
                  icon: const Icon(Icons.notifications_outlined),
                  tooltip: 'Notifications',
                  onPressed: controller.openNotifications,
                ),
                if (unreadCount > 0)
                  Positioned(
                    right: 8,
                    top: 8,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        color: AppTheme.errorColor,
                        shape: BoxShape.circle,
                      ),
                      constraints: const BoxConstraints(
                        minWidth: 16,
                        minHeight: 16,
                      ),
                      child: Text(
                        unreadCount > 99 ? '99+' : unreadCount.toString(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
              ],
            ),
            IconButton(
              icon: const Icon(Icons.logout_rounded),
              tooltip: 'Logout',
              onPressed: () => _confirmLogout(context),
            ),
          ],
        ),
        body: RefreshIndicator(
          onRefresh: controller.refreshDashboard,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Short greeting with the role shown once.
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    Text(
                      'Hello, ${user?.name ?? 'User'}',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    _buildRoleChip(theme, role),
                  ],
                ),
                const SizedBox(height: 16),

                // Quick actions (only for roles with matching permission, never admin).
                if (!isAdmin) ...[
                  if (Permissions.canCreateOrders(role) || Permissions.canRecordPayments(role)) ...[
                    Text(
                      'Quick actions',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        const spacing = 12.0;
                        final actionWidth = constraints.maxWidth < 360
                            ? constraints.maxWidth
                            : (constraints.maxWidth - spacing) / 2;
                        return Wrap(
                          spacing: spacing,
                          runSpacing: spacing,
                          children: [
                            if (Permissions.canCreateOrders(role))
                              SizedBox(
                                width: actionWidth,
                                child: _buildQuickAction(
                                  context,
                                  icon: Icons.add_shopping_cart_rounded,
                                  label: 'New order',
                                  color: AppTheme.primaryAccent,
                                  onTap: _openNewOrder,
                                ),
                              ),
                            if (Permissions.canRecordPayments(role))
                              SizedBox(
                                width: actionWidth,
                                child: _buildQuickAction(
                                  context,
                                  icon: Icons.payments_rounded,
                                  label: 'Receive payment',
                                  color: AppTheme.successColor,
                                  onTap: controller.openCustomersWithDues,
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 20),
                  ],
                ],

                // Admin Overview Dashboard or Standard Dashboard
                if (isAdmin)
                  _buildAdminOverviewSection(context, theme)
                else
                  _buildStandardOverviewSection(context, theme),

                const SizedBox(height: 24),

                // Modules Grid
                if (modules.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(top: 16),
                    child: EmptyState(
                      title: 'No Modules',
                      message: 'No modules are assigned to your role',
                      icon: Icons.block_rounded,
                    ),
                  )
                else ...[
                  Text(
                    'Modules',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      const spacing = 12.0;
                      final tileWidth = constraints.maxWidth < 280
                          ? constraints.maxWidth
                          : (constraints.maxWidth - spacing) / 2;
                      return Wrap(
                        spacing: spacing,
                        runSpacing: spacing,
                        children: [
                          for (final module in modules)
                            _buildModuleCard(context, module, tileWidth),
                        ],
                      );
                    },
                  ),
                ],
              ],
            ),
          ),
        ),
      );
    });
  }

  Widget _buildAdminOverviewSection(BuildContext context, ThemeData theme) {
    final overview = controller.adminOverview.value;
    final isLoading = controller.isLoadingAdminOverview.value;

    if (isLoading && overview == null) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 32),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (overview == null) {
      return const SizedBox.shrink();
    }

    final pendingCount = overview.users.pending;
    final failedLogins24h = overview.failedLogins24h;
    final hasAttention = pendingCount > 0 || failedLogins24h > 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // a. "Needs attention" Section
        Text(
          'Needs attention',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
            color: AppTheme.textPrimary,
          ),
        ),
        const SizedBox(height: 10),
        if (!hasAttention)
          AppCard(
            backgroundColor: AppTheme.successContainer,
            borderColor: AppTheme.successColor.withValues(alpha: 0.3),
            padding: const EdgeInsets.all(16),
            child: const Row(
              children: [
                Icon(Icons.check_circle_rounded, color: AppTheme.successColor, size: 24),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'All clear — No pending sign-ups or failed login alerts requiring attention.',
                    style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.successColor),
                  ),
                ),
              ],
            ),
          )
        else
          LayoutBuilder(
            builder: (context, constraints) {
              const spacing = 12.0;
              final cardWidth = constraints.maxWidth < 360
                  ? constraints.maxWidth
                  : (constraints.maxWidth - spacing) / 2;
              return Wrap(
                spacing: spacing,
                runSpacing: spacing,
                children: [
                  SizedBox(
                    width: cardWidth,
                    child: AppCard(
                      onTap: () => Get.toNamed<void>(AppRoutes.users, arguments: {'tab': 'pending'}),
                      backgroundColor: pendingCount > 0 ? const Color(0xFFFFFBEB) : Colors.white,
                      borderColor: pendingCount > 0 ? const Color(0xFFFDE68A) : AppTheme.borderColor,
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Expanded(
                                child: Text(
                                  'Pending sign-ups',
                                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Chip(
                                label: Text('$pendingCount'),
                                backgroundColor: pendingCount > 0 ? const Color(0xFFD97706) : AppTheme.textSecondary,
                                labelStyle: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          if (overview.pendingPreview.isEmpty)
                            const Text('No pending requests', style: TextStyle(color: AppTheme.textSecondary, fontSize: 11))
                          else
                            ...overview.pendingPreview.take(3).map((p) => Text(
                                  '• ${p.name}',
                                  style: const TextStyle(fontSize: 11, color: AppTheme.textPrimary),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                )),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(
                    width: cardWidth,
                    child: AppCard(
                      onTap: () => Get.toNamed<void>(AppRoutes.audit, arguments: {'action': 'auth.login_failed'}),
                      backgroundColor: failedLogins24h > 0 ? AppTheme.errorContainer : Colors.white,
                      borderColor: failedLogins24h > 0 ? AppTheme.errorColor.withValues(alpha: 0.3) : AppTheme.borderColor,
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Expanded(
                                child: Text(
                                  'Failed logins',
                                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Chip(
                                label: Text('$failedLogins24h'),
                                backgroundColor: failedLogins24h > 0 ? AppTheme.errorColor : AppTheme.textSecondary,
                                labelStyle: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Last 24 hours · tap to review',
                            style: TextStyle(fontSize: 11, color: AppTheme.textSecondary),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        const SizedBox(height: 20),

        // b. "Users" Section (One full-width Active Users card + 3 status cards)
        _AdminUsersSection(users: overview.users),
        const SizedBox(height: 20),

        // c. "Today" Section (2 columns of equal width x 3 rows)
        Text(
          'Today',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
            color: AppTheme.textPrimary,
          ),
        ),
        const SizedBox(height: 10),
        LayoutBuilder(
          builder: (context, constraints) {
            const spacing = 12.0;
            final cardWidth = (constraints.maxWidth - spacing) / 2;
            final act = overview.activityToday;

            Widget buildTodayStat(String title, int val, IconData icon) {
              final isZero = val == 0;
              final col = isZero ? AppTheme.textSecondary : AppTheme.primaryAccent;
              return SizedBox(
                width: cardWidth,
                child: AppCard(
                  padding: const EdgeInsets.all(10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(icon, size: 16, color: col),
                          const SizedBox(width: 4),
                          Expanded(child: Text(title, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600), maxLines: 1, overflow: TextOverflow.ellipsis)),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text('$val', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: col)),
                    ],
                  ),
                ),
              );
            }

            return Wrap(
              spacing: spacing,
              runSpacing: spacing,
              children: [
                buildTodayStat('Logins', act.logins, Icons.login_rounded),
                buildTodayStat('Failed today', act.failedLogins, Icons.gpp_bad_rounded),
                buildTodayStat('Signups', act.signups, Icons.person_add_rounded),
                buildTodayStat('Orders', act.ordersCreated, Icons.shopping_bag_rounded),
                buildTodayStat('Payments', act.paymentsRecorded, Icons.payments_rounded),
                buildTodayStat('Stock moves', act.stockMovements, Icons.inventory_2_rounded),
              ],
            );
          },
        ),
        const SizedBox(height: 20),

        // d. "Recent activity" Section
        _AdminRecentActivitySection(recentAudit: overview.recentAudit),
        const SizedBox(height: 20),

        // e. "Business snapshot (read-only)" Section
        _buildBusinessSnapshotSection(theme),
      ],
    );
  }

  Widget _buildBusinessSnapshotSection(ThemeData theme) {
    final summary = controller.summary.value;
    if (summary == null) return const SizedBox.shrink();

    return ExpansionTile(
      title: const Text('Business snapshot (read-only)', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppTheme.textSecondary)),
      tilePadding: EdgeInsets.zero,
      childrenPadding: EdgeInsets.zero,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            const spacing = 12.0;
            final cardWidth = constraints.maxWidth < 360
                ? constraints.maxWidth
                : (constraints.maxWidth - spacing) / 2;
            return Wrap(
              spacing: spacing,
              runSpacing: spacing,
              children: [
                if (summary.sales != null)
                  _buildKpiCard(
                    context,
                    width: cardWidth,
                    title: "Today's Sales",
                    amount: summary.sales!.todayTotal,
                    color: AppTheme.primaryAccent,
                    icon: Icons.today_rounded,
                    onTap: () => Get.toNamed<void>(AppRoutes.orders),
                  ),
                if (summary.receivables != null)
                  _buildKpiCard(
                    context,
                    width: cardWidth,
                    title: 'Total Outstanding',
                    amount: summary.receivables!.totalOutstanding,
                    color: const Color(0xFFEA580C),
                    icon: Icons.account_balance_wallet_rounded,
                    onTap: () => controller.openCustomersWithDues(),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _buildStandardOverviewSection(BuildContext context, ThemeData theme) {
    final summary = controller.summary.value;
    final isLoading = controller.isLoadingSummary.value;
    final error = controller.summaryError.value;

    if (isLoading && summary == null) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 32),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (error != null && summary == null) {
      return ErrorState(
        message: error,
        onRetry: controller.fetchDashboardSummary,
      );
    }
    if (summary == null) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (summary.sales != null ||
            summary.collections != null ||
            summary.receivables != null) ...[
          Text(
            'Overview',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (context, constraints) {
              const spacing = 12.0;
              final cardWidth = constraints.maxWidth < 360
                  ? constraints.maxWidth
                  : (constraints.maxWidth - spacing) / 2;
              return Wrap(
                spacing: spacing,
                runSpacing: spacing,
                children: [
                  if (summary.sales != null) ...[
                    _buildKpiCard(
                      context,
                      width: cardWidth,
                      title: "Today's Sales",
                      subtitle: _ordersCountLabel(summary.sales!.todayOrders),
                      amount: summary.sales!.todayTotal,
                      color: AppTheme.primaryAccent,
                      icon: Icons.today_rounded,
                      onTap: controller.accessibleModules.any((m) => m.key == 'orders')
                          ? () => Get.toNamed<void>(AppRoutes.orders)
                              ?.then((_) => controller.refreshDashboard())
                          : null,
                    ),
                    _buildKpiCard(
                      context,
                      width: cardWidth,
                      title: 'This Month',
                      subtitle: _ordersCountLabel(summary.sales!.monthOrders),
                      amount: summary.sales!.monthTotal,
                      color: const Color(0xFF4F46E5), // Indigo 600
                      icon: Icons.calendar_month_rounded,
                      onTap: controller.accessibleModules.any((m) => m.key == 'orders')
                          ? () => Get.toNamed<void>(AppRoutes.orders)
                              ?.then((_) => controller.refreshDashboard())
                          : null,
                    ),
                  ],
                  if (summary.collections != null)
                    _buildKpiCard(
                      context,
                      width: cardWidth,
                      title: 'Collected Today',
                      amount: summary.collections!.todayTotal,
                      color: AppTheme.successColor,
                      icon: Icons.payments_rounded,
                      onTap: controller.accessibleModules.any((m) => m.key == 'collections')
                          ? () {
                              final now = DateTime.now();
                              final todayStr = '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
                              Get.toNamed<void>(
                                AppRoutes.collections,
                                arguments: {'from': todayStr, 'to': todayStr},
                              )?.then((_) => controller.refreshDashboard());
                            }
                          : null,
                    ),
                  if (summary.receivables != null)
                    _buildKpiCard(
                      context,
                      width: cardWidth,
                      title: 'Total Outstanding',
                      subtitle: _customerCountLabel(
                        summary.receivables!.customersWithDues,
                      ),
                      amount: summary.receivables!.totalOutstanding,
                      color: const Color(0xFFEA580C), // Orange 600
                      icon: Icons.account_balance_wallet_rounded,
                      onTap: controller.canViewCustomers
                          ? controller.openCustomersWithDues
                          : null,
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 20),
        ],

        // Transfers Pending Banner
        if (summary.transfers != null) ...[
          AppCard(
            onTap: () => Get.toNamed<void>(AppRoutes.transfers)
                ?.then((_) => controller.refreshDashboard()),
            backgroundColor: const Color(0xFFFFFBEB), // Amber 50
            borderColor: const Color(0xFFFDE68A), // Amber 200
            padding: const EdgeInsets.all(12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: const BoxDecoration(
                          color: Color(0xFFFEF3C7),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.local_shipping_outlined,
                          size: 18,
                          color: Color(0xFFD97706),
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Pending Stock Transfers',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                            color: Color(0xFF92400E),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Chip(
                  label: Text('${summary.transfers!.pendingCount}'),
                  backgroundColor: const Color(0xFFD97706),
                  labelStyle: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
        ],

        // Low Stock Items Section
        if (summary.inventory != null &&
            summary.inventory!.lowStockItems.isNotEmpty) ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Low Stock Items (${summary.inventory!.lowStockCount})',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textPrimary,
                  ),
                ),
              ),
              TextButton(
                onPressed: () => Get.toNamed<void>(AppRoutes.stock)
                    ?.then((_) => controller.refreshDashboard()),
                child: const Text('View all stock'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: summary.inventory!.lowStockItems.length > 5
                ? 5
                : summary.inventory!.lowStockItems.length,
            separatorBuilder: (context, index) =>
                const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final item = summary.inventory!.lowStockItems[index];
              return AppCard(
                onTap: () => Get.toNamed<void>(AppRoutes.stock)
                    ?.then((_) => controller.refreshDashboard()),
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.productName,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    Text(
                      '${item.warehouseName} • SKU: ${item.sku}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppTheme.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: StatusChip(
                          status: 'low',
                          label:
                              '${item.quantity} / ${item.reorderLevel} ${item.unit}',
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 24),
        ],
      ],
    );
  }

  Widget _buildRoleChip(ThemeData theme, AppRole role) {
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

  Widget _buildQuickAction(
    BuildContext context, {
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    final theme = Theme.of(context);
    return AppCard(
      onTap: onTap,
      backgroundColor: Colors.white,
      borderColor: AppTheme.borderColor,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 18, color: color),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.bold,
                color: AppTheme.textPrimary,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _ordersCountLabel(int count) {
    return '$count ${count == 1 ? 'order' : 'orders'}';
  }

  String _customerCountLabel(int count) {
    return '$count ${count == 1 ? 'customer' : 'customers'}';
  }

  bool _isAmountZero(String amount) {
    final dec = Decimal.tryParse(amount.trim());
    return dec == null || dec == Decimal.zero;
  }

  Widget _buildKpiCard(
    BuildContext context, {
    required double width,
    required String title,
    String? subtitle,
    required String amount,
    required Color color,
    required IconData icon,
    VoidCallback? onTap,
  }) {
    final theme = Theme.of(context);
    final isZero = _isAmountZero(amount);
    final displayColor = isZero ? AppTheme.textSecondary : color;

    return SizedBox(
      width: width,
      height: 104,
      child: AppCard(
        onTap: onTap,
        backgroundColor: Colors.white,
        borderColor: AppTheme.borderColor,
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, size: 18, color: displayColor),
                const SizedBox(width: 6),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppTheme.textSecondary,
                          fontWeight: FontWeight.w600,
                          fontSize: 11,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (subtitle != null)
                        Text(
                          subtitle,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: AppTheme.textSecondary,
                            fontSize: 10,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                    ],
                  ),
                ),
                if (onTap != null)
                  Icon(Icons.chevron_right_rounded, size: 18, color: displayColor),
              ],
            ),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: MoneyText(
                amount: amount,
                fontSize: 16,
                color: displayColor,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildModuleCard(
    BuildContext context,
    ModuleItem module,
    double width,
  ) {
    final theme = Theme.of(context);
    final isApprovals = module.key == 'approvals';
    final pendingApprovalsCount = controller.pendingApprovalsCount.value;

    return SizedBox(
      width: width,
      child: AppCard(
        onTap: () => controller.openModule(module),
        padding: const EdgeInsets.all(10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryLight,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    module.icon,
                    color: theme.colorScheme.primary,
                    size: 18,
                  ),
                ),
                if (isApprovals && pendingApprovalsCount > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.errorColor,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      pendingApprovalsCount.toString(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 11,
                      ),
                    ),
                  )
                else if (!module.isBuilt)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.borderColor,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'Soon',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: AppTheme.textSecondary,
                        fontSize: 10,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              module.title,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: AppTheme.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AdminUsersSection extends StatefulWidget {
  const _AdminUsersSection({required this.users});

  final AdminUsersOverview users;

  @override
  State<_AdminUsersSection> createState() => _AdminUsersSectionState();
}

class _AdminUsersSectionState extends State<_AdminUsersSection> {
  bool _isExpanded = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final activeRoles = widget.users.activeByRole.entries
        .where((e) => e.value > 0)
        .toList();

    final totalRoleCount = activeRoles.fold<int>(0, (sum, e) => sum + e.value);

    final roleDescriptions = activeRoles
        .map((e) => '${AppRole.fromBackend(e.key)?.displayName ?? e.key}: ${e.value}')
        .join(', ');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Users',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
            color: AppTheme.textPrimary,
          ),
        ),
        const SizedBox(height: 10),

        // Full-width Active Users Card
        AppCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              InkWell(
                key: const Key('active_users_header_tap'),
                onTap: () => Get.toNamed<void>(AppRoutes.users, arguments: {'tab': 'active'}),
                borderRadius: BorderRadius.circular(10),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Active users',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                      ),
                      Text(
                        '${widget.users.active}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 20,
                          color: AppTheme.successColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),

              // Decorative Segmented Bar with Semantics
              Semantics(
                label: 'Role proportions: ${roleDescriptions.isNotEmpty ? roleDescriptions : 'No active users'}',
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: SizedBox(
                    height: 6,
                    child: totalRoleCount == 0
                        ? Container(color: AppTheme.borderColor)
                        : Row(
                            children: activeRoles.map((e) {
                              final roleObj = AppRole.fromBackend(e.key);
                              final color = roleObj?.color ?? AppTheme.primaryAccent;
                              return Expanded(
                                flex: e.value,
                                child: Container(color: color),
                              );
                            }).toList(),
                          ),
                  ),
                ),
              ),
              const SizedBox(height: 10),

              // By role expander
              if (activeRoles.isNotEmpty) ...[
                InkWell(
                  key: const Key('active_users_by_role_toggle'),
                  onTap: () => setState(() => _isExpanded = !_isExpanded),
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'By role',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                        AnimatedRotation(
                          turns: _isExpanded ? 0.5 : 0.0,
                          duration: const Duration(milliseconds: 200),
                          child: const Icon(
                            Icons.keyboard_arrow_down_rounded,
                            size: 20,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                AnimatedSize(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeInOut,
                  child: _isExpanded
                      ? Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Wrap(
                            spacing: 16,
                            runSpacing: 8,
                            children: activeRoles.map((e) {
                              final roleObj = AppRole.fromBackend(e.key);
                              final roleName = roleObj?.displayName ?? e.key;
                              return SizedBox(
                                width: 140,
                                child: Text(
                                  '$roleName · ${e.value}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.textPrimary,
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Status Row (Pending, Disabled, Rejected)
        Row(
          children: [
            _buildStatusChipCard(
              label: 'Pending',
              count: widget.users.pending,
              activeColor: const Color(0xFFD97706),
              activeBg: const Color(0xFFFFFBEB),
              key: 'users_pending_chip',
              onTap: () => Get.toNamed<void>(AppRoutes.users, arguments: {'tab': 'pending'}),
            ),
            const SizedBox(width: 8),
            _buildStatusChipCard(
              label: 'Disabled',
              count: widget.users.disabled,
              activeColor: AppTheme.errorColor,
              activeBg: AppTheme.errorContainer,
              key: 'users_disabled_chip',
              onTap: () => Get.toNamed<void>(AppRoutes.users, arguments: {'tab': 'disabled'}),
            ),
            const SizedBox(width: 8),
            _buildStatusChipCard(
              label: 'Rejected',
              count: widget.users.rejected,
              activeColor: AppTheme.errorColor,
              activeBg: AppTheme.errorContainer,
              key: 'users_rejected_chip',
              onTap: () => Get.toNamed<void>(AppRoutes.users, arguments: {'tab': 'rejected'}),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStatusChipCard({
    required String label,
    required int count,
    required Color activeColor,
    required Color activeBg,
    required String key,
    required VoidCallback onTap,
  }) {
    final isPositive = count > 0;
    final fg = isPositive ? activeColor : AppTheme.textSecondary;
    final bg = isPositive ? activeBg : Colors.white;

    return Expanded(
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: AppCard(
          key: Key(key),
          onTap: onTap,
          backgroundColor: bg,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: fg,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Text(
                '$count',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: fg,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AdminRecentActivitySection extends StatefulWidget {
  const _AdminRecentActivitySection({required this.recentAudit});

  final List<AdminRecentAuditItem> recentAudit;

  @override
  State<_AdminRecentActivitySection> createState() => _AdminRecentActivitySectionState();
}

class _AdminRecentActivitySectionState extends State<_AdminRecentActivitySection> {
  bool _isExpanded = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final totalLogs = widget.recentAudit;
    final shownLogs = _isExpanded ? totalLogs : totalLogs.take(5).toList();
    final remainingCount = totalLogs.length - 5;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Recent activity',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: AppTheme.textPrimary,
              ),
            ),
            TextButton(
              onPressed: () => Get.toNamed<void>(AppRoutes.audit),
              child: const Text('View all'),
            ),
          ],
        ),
        const SizedBox(height: 6),
        if (totalLogs.isEmpty)
          const Text('No recent activity records', style: TextStyle(color: AppTheme.textSecondary, fontSize: 12))
        else ...[
          AnimatedSize(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeInOut,
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: shownLogs.length,
              separatorBuilder: (context, index) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final log = shownLogs[index];
                final auditLogModel = AuditLog(
                  id: log.id,
                  action: log.action,
                  entityType: log.entityType,
                  entityId: log.entityId,
                  createdAt: log.createdAt,
                  actorName: log.actorName,
                  actorEmployeeId: log.actorEmployeeId,
                );

                final actorText = DashboardView._resolveActorText(log.action, log.actorName, log.actorEmployeeId);
                final timeText = DashboardView._formatRelativeTime(log.createdAt);

                return ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: AppCard(
                    onTap: () => DashboardView._onRecentAuditTap(log.action),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    child: Row(
                      children: [
                        const Icon(Icons.history_rounded, size: 16, color: AppTheme.textSecondary),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(auditLogModel.formattedAction, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                              Text(actorText, style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary)),
                            ],
                          ),
                        ),
                        if (timeText.isNotEmpty) ...[
                          Text(timeText, style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary)),
                          const SizedBox(width: 4),
                        ],
                        const Icon(Icons.chevron_right_rounded, size: 18, color: AppTheme.textSecondary),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          if (totalLogs.length > 5) ...[
            const SizedBox(height: 8),
            Center(
              child: TextButton.icon(
                key: const Key('recent_activity_expand_toggle'),
                onPressed: () => setState(() => _isExpanded = !_isExpanded),
                icon: Icon(
                  _isExpanded ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
                  size: 18,
                ),
                label: Text(
                  _isExpanded ? 'Show less' : 'Show $remainingCount more',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ],
      ],
    );
  }
}
