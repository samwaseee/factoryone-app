// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app_routes.dart';
import '../../../core/constants/app_roles.dart';
import '../../../core/constants/role_modules.dart';
import '../../../core/widgets/widgets.dart';
import '../controllers/dashboard_controller.dart';

class DashboardView extends GetView<DashboardController> {
  const DashboardView({super.key});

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

      return Scaffold(
        appBar: AppBar(
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'FactoryOne',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
              ),
              if (user != null)
                Text(
                  user.email,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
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
                      decoration: BoxDecoration(
                        color: theme.colorScheme.error,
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
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
              ],
            ),
            Container(
              margin: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: role.color.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: role.color.withValues(alpha: 0.5),
                ),
              ),
              child: Center(
                child: Text(
                  role.displayName,
                  style: TextStyle(
                    color: role.color,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.logout_rounded),
              tooltip: 'Logout',
              onPressed: controller.authController.logout,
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
                // Welcome Card
                Card(
                  elevation: 0,
                  color: theme.colorScheme.surfaceContainerHigh,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 28,
                          backgroundColor: role.color,
                          child: Text(
                            (user != null && user.name.isNotEmpty)
                                ? user.name[0].toUpperCase()
                                : role.displayName[0].toUpperCase(),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Welcome, ${user?.name ?? 'User'}',
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Role: ${role.displayName} • ${modules.length} modules available',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),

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
                  if (summary.sales != null || summary.collections != null || summary.receivables != null) ...[
                    Text(
                      'Overview',
                      style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 12),
                    GridView.count(
                      crossAxisCount: 2,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      childAspectRatio: 1.35,
                      children: [
                        if (summary.sales != null) ...[
                          _buildKpiCard(
                            context,
                            title: 'Today Sales (${summary.sales!.todayOrders} orders)',
                            amount: summary.sales!.todayTotal,
                            color: Colors.blue,
                            icon: Icons.today_rounded,
                          ),
                          _buildKpiCard(
                            context,
                            title: 'Month Sales (${summary.sales!.monthOrders} orders)',
                            amount: summary.sales!.monthTotal,
                            color: Colors.indigo,
                            icon: Icons.calendar_month_rounded,
                          ),
                        ],
                        if (summary.collections != null)
                          _buildKpiCard(
                            context,
                            title: 'Collected Today',
                            amount: summary.collections!.todayTotal,
                            color: Colors.green,
                            icon: Icons.payments_rounded,
                          ),
                        if (summary.receivables != null)
                          _buildKpiCard(
                            context,
                            title: 'Total Outstanding (${summary.receivables!.customersWithDues} cust.)',
                            amount: summary.receivables!.totalOutstanding,
                            color: Colors.deepOrange,
                            icon: Icons.account_balance_wallet_rounded,
                            onTap: controller.canViewCustomers
                                ? controller.openCustomersWithDues
                                : null,
                          ),
                      ],
                    ),
                    const SizedBox(height: 20),
                  ],

                  // Transfers Pending Chip
                  if (summary.transfers != null) ...[
                    InkWell(
                      onTap: () => Get.toNamed<void>(AppRoutes.transfers)?.then((_) => controller.refreshDashboard()),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.amber.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.amber.withValues(alpha: 0.4)),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Row(
                              children: [
                                Icon(Icons.local_shipping_outlined, color: Colors.amber),
                                SizedBox(width: 10),
                                Text(
                                  'Pending Stock Transfers',
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                              ],
                            ),
                            Chip(
                              label: Text('${summary.transfers!.pendingCount}'),
                              backgroundColor: Colors.amber,
                              labelStyle: const TextStyle(fontWeight: FontWeight.bold, color: Colors.black),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],

                  // Inventory Low Stock List (up to 5 items)
                  if (summary.inventory != null && summary.inventory!.lowStockItems.isNotEmpty) ...[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Low Stock Items (${summary.inventory!.lowStockCount})',
                          style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        TextButton(
                          onPressed: () => Get.toNamed<void>(AppRoutes.stock)?.then((_) => controller.refreshDashboard()),
                          child: const Text('View all stock'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: summary.inventory!.lowStockItems.length > 5 ? 5 : summary.inventory!.lowStockItems.length,
                      separatorBuilder: (context, index) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final item = summary.inventory!.lowStockItems[index];
                        return AppCard(
                          onTap: () => Get.toNamed<void>(AppRoutes.stock)?.then((_) => controller.refreshDashboard()),
                          padding: const EdgeInsets.all(12),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(item.productName, style: const TextStyle(fontWeight: FontWeight.bold)),
                                    Text('${item.warehouseName} • SKU: ${item.sku}', style: theme.textTheme.bodySmall),
                                  ],
                                ),
                              ),
                              StatusChip(
                                status: 'low',
                                label: '${item.quantity} / ${item.reorderLevel} ${item.unit}',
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
                      title: 'No Modules Assigned',
                      message: 'No modules are assigned to your role',
                      icon: Icons.block_rounded,
                    ),
                  )
                else ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Modules',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        '${modules.length} Assigned',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: modules.length,
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      childAspectRatio: 1.1,
                    ),
                    itemBuilder: (context, index) {
                      final module = modules[index];
                      return _buildModuleCard(context, module);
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

  Widget _buildKpiCard(
    BuildContext context, {
    required String title,
    required String amount,
    required Color color,
    required IconData icon,
    VoidCallback? onTap,
  }) {
    final theme = Theme.of(context);
    return AppCard(
      onTap: onTap,
      backgroundColor: color.withValues(alpha: 0.1),
      borderColor: color.withValues(alpha: 0.3),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: color),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  title,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (onTap != null)
                Icon(Icons.chevron_right_rounded, size: 18, color: color),
            ],
          ),
          MoneyText(
            amount: amount,
            fontSize: 16,
            color: color,
            fontWeight: FontWeight.bold,
          ),
        ],
      ),
    );
  }

  Widget _buildModuleCard(BuildContext context, ModuleItem module) {
    final theme = Theme.of(context);
    final isApprovals = module.key == 'approvals';
    final pendingApprovalsCount = controller.pendingApprovalsCount.value;

    return Card(
      elevation: 1,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: InkWell(
        onTap: () => controller.openModule(module),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      module.icon,
                      color: theme.colorScheme.onPrimaryContainer,
                      size: 26,
                    ),
                  ),
                  if (isApprovals && pendingApprovalsCount > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.error,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        pendingApprovalsCount.toString(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    )
                  else if (!module.isBuilt)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        'Soon',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.outline,
                          fontSize: 10,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    module.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (module.description != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      module.description!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
