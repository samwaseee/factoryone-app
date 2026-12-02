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
import '../../orders/models/sales_order.dart';
import '../../orders/views/create_order_view.dart';
import '../../orders/views/order_detail_view.dart';
import '../controllers/dashboard_controller.dart';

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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Obx(() {
      final user = controller.currentUser;
      final role = controller.currentRole;
      final modules = controller.accessibleModules;
      final unreadCount = controller.notificationController.unreadCount.value;
      final summary = controller.summary.value;
      final isLoading = controller.isLoadingSummary.value;
      final error = controller.summaryError.value;
      final canCreateOrders = Permissions.canCreateOrders(role);
      final canReceivePayments = Permissions.canRecordPayments(role);
      final showQuickActions = canCreateOrders || canReceivePayments;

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

                // Quick actions (only for roles with the matching permission).
                if (showQuickActions) ...[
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
                          if (canCreateOrders)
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
                          if (canReceivePayments)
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

                // Dashboard Summary Sections
                if (isLoading && summary == null)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 32),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (error != null && summary == null)
                  ErrorState(
                    message: error,
                    onRetry: controller.fetchDashboardSummary,
                  )
                else if (summary != null) ...[
                  // KPI Cards Section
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
