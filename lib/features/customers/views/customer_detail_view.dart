// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/constants/app_roles.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/controllers/auth_controller.dart';
import '../controllers/customer_detail_controller.dart';
import '../controllers/customer_list_controller.dart';
import '../models/customer.dart';
import 'customer_form_view.dart';

class CustomerDetailView extends StatefulWidget {
  const CustomerDetailView({
    super.key,
    required this.customerId,
  });

  final int customerId;

  @override
  State<CustomerDetailView> createState() => _CustomerDetailViewState();
}

class _CustomerDetailViewState extends State<CustomerDetailView> {
  late final CustomerDetailController controller;

  @override
  void initState() {
    super.initState();
    controller = Get.put(CustomerDetailController());
    controller.fetchCustomerDetails(widget.customerId);
  }

  bool _canManageCustomers() {
    final authController = Get.find<AuthController>();
    final role = authController.currentUser.value?.role;
    return role == AppRole.sales_officer ||
        role == AppRole.manager ||
        role == AppRole.admin;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Customer Details'),
        actions: [
          Obx(() {
            final cust = controller.customer.value;
            if (cust != null && _canManageCustomers()) {
              return IconButton(
                icon: const Icon(Icons.edit_outlined),
                tooltip: 'Edit Customer',
                onPressed: () async {
                  final updated = await Get.to<Customer?>(
                    () => CustomerFormView(customer: cust),
                  );
                  if (updated != null) {
                    controller.fetchCustomerDetails(widget.customerId);
                    if (Get.isRegistered<CustomerListController>()) {
                      Get.find<CustomerListController>().refreshList();
                    }
                  }
                },
              );
            }
            return const SizedBox.shrink();
          }),
        ],
      ),
      body: Obx(() {
        if (controller.isLoading.value) {
          return const Center(child: CircularProgressIndicator());
        }

        if (controller.errorMessage.value != null) {
          return ErrorState(
            message: controller.errorMessage.value!,
            onRetry: () => controller.fetchCustomerDetails(widget.customerId),
          );
        }

        final cust = controller.customer.value;
        if (cust == null) {
          return const EmptyState(
            title: 'Customer Not Found',
            message: 'The requested customer profile could not be retrieved.',
          );
        }

        final ledgerList = controller.ledgerItems;

        return RefreshIndicator(
          onRefresh: controller.refreshDetails,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Profile Header Card
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 30,
                            backgroundColor: theme.colorScheme.primary,
                            child: Text(
                              cust.name.isNotEmpty ? cust.name[0].toUpperCase() : 'C',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 24,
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
                                  cust.name,
                                  style: theme.textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                StatusChip(
                                  status: cust.isActive ? 'active' : 'inactive',
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      const Divider(),
                      const SizedBox(height: 8),
                      _buildInfoRow(
                        context,
                        icon: Icons.phone_outlined,
                        label: 'Phone',
                        value: cust.phone ?? 'Not specified',
                      ),
                      const SizedBox(height: 8),
                      _buildInfoRow(
                        context,
                        icon: Icons.location_on_outlined,
                        label: 'Address',
                        value: cust.address ?? 'Not specified',
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Icon(
                            Icons.credit_card_outlined,
                            size: 18,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Credit Limit: ',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          MoneyText(
                            amount: cust.creditLimit,
                            color: theme.colorScheme.primary,
                            fontWeight: FontWeight.bold,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'Financial Overview',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _buildMetricCard(
                        context,
                        title: 'Total Ordered',
                        amount: cust.totalOrdered ?? '0.00',
                        color: Colors.blue,
                        icon: Icons.shopping_cart_outlined,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildMetricCard(
                        context,
                        title: 'Total Paid',
                        amount: cust.totalPaid ?? '0.00',
                        color: Colors.green,
                        icon: Icons.payments_outlined,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _buildMetricCard(
                  context,
                  title: 'Outstanding Balance',
                  amount: cust.outstanding ?? '0.00',
                  color: Colors.deepOrange,
                  icon: Icons.account_balance_wallet_outlined,
                  isFullWidth: true,
                ),

                const SizedBox(height: 28),

                // Customer Ledger Section
                Text(
                  'Customer Ledger History',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                if (controller.isLedgerLoading.value)
                  const Center(child: Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator()))
                else if (controller.ledgerError.value != null)
                  ErrorState(
                    message: controller.ledgerError.value!,
                    onRetry: () => controller.fetchLedger(widget.customerId),
                  )
                else if (ledgerList.isEmpty)
                  const EmptyState(
                    title: 'No Ledger Records',
                    message: 'There are no ledger transactions recorded for this customer.',
                    icon: Icons.receipt_long_outlined,
                  )
                else
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: ledgerList.length,
                    separatorBuilder: (context, index) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final item = ledgerList[index];
                      final isPayment = item.eventType.toLowerCase() == 'payment';

                      return AppCard(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                StatusChip(
                                  status: isPayment ? 'paid' : 'draft',
                                  label: item.eventType.toUpperCase(),
                                ),
                                Text(
                                  _formatDate(item.occurredAt),
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.outline,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            if (item.reference != null && item.reference!.isNotEmpty)
                              Text(
                                'Ref: ${item.reference}',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            const SizedBox(height: 8),
                            const Divider(height: 1),
                            const SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Amount',
                                      style: theme.textTheme.bodySmall?.copyWith(
                                        color: theme.colorScheme.outline,
                                      ),
                                    ),
                                    MoneyText(
                                      amount: item.amount,
                                      color: isPayment ? Colors.green.shade800 : theme.colorScheme.onSurface,
                                    ),
                                  ],
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      'Running Balance',
                                      style: theme.textTheme.bodySmall?.copyWith(
                                        color: theme.colorScheme.outline,
                                      ),
                                    ),
                                    MoneyText(
                                      amount: item.balance,
                                      color: Colors.deepOrange,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
              ],
            ),
          ),
        );
      }),
    );
  }

  Widget _buildInfoRow(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String value,
  }) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: theme.colorScheme.onSurfaceVariant),
        const SizedBox(width: 8),
        Text(
          '$label: ',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMetricCard(
    BuildContext context, {
    required String title,
    required String amount,
    required Color color,
    required IconData icon,
    bool isFullWidth = false,
  }) {
    final theme = Theme.of(context);
    return AppCard(
      backgroundColor: color.withValues(alpha: 0.1),
      borderColor: color.withValues(alpha: 0.3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: color),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          MoneyText(
            amount: amount,
            fontSize: isFullWidth ? 20 : 16,
            color: color,
            fontWeight: FontWeight.bold,
          ),
        ],
      ),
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
