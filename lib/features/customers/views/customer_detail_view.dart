import 'package:decimal/decimal.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/constants/permissions.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/controllers/auth_controller.dart';
import '../../collections/controllers/collections_controller.dart';
import '../../collections/views/receive_payment_sheet.dart';
import '../../orders/models/sales_order.dart';
import '../../orders/views/create_order_view.dart';
import '../../orders/views/order_detail_view.dart';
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
    return role != null && Permissions.canManageCustomers(role);
  }

  bool _canRecordPayments() {
    final authController = Get.find<AuthController>();
    final role = authController.currentUser.value?.role;
    return role != null && Permissions.canRecordPayments(role);
  }

  bool _canCreateOrders() {
    final authController = Get.find<AuthController>();
    final role = authController.currentUser.value?.role;
    return role != null && Permissions.canCreateOrders(role);
  }

  Future<void> _openCreateOrder(Customer cust) async {
    final created = await Get.to<SalesOrder?>(
      () => CreateOrderView(initialCustomer: cust),
    );
    if (created != null) {
      controller.fetchCustomerDetails(widget.customerId);
      if (Get.isRegistered<CustomerListController>()) {
        Get.find<CustomerListController>().refreshList();
      }
      Get.to<void>(() => OrderDetailView(orderId: created.id));
    }
  }

  void _openReceivePayment(Customer cust) {
    showReceivePaymentSheet(
      context,
      customerId: cust.id,
      customerName: cust.name,
      initialOutstanding: cust.outstanding ?? '0.00',
      onSuccess: (result) {
        controller.fetchCustomerDetails(widget.customerId);
        if (Get.isRegistered<CustomerListController>()) {
          Get.find<CustomerListController>().refreshList();
        }
        if (Get.isRegistered<CollectionsController>()) {
          Get.find<CollectionsController>().refreshList();
        }
      },
    );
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
            if (cust == null) return const SizedBox.shrink();
            return Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_canCreateOrders())
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: TextButton.icon(
                      key: const Key('customer-detail-new-order'),
                      onPressed: () => _openCreateOrder(cust),
                      icon: const Icon(Icons.add_shopping_cart_rounded, size: 18),
                      label: const Text(
                        'New order',
                        style: TextStyle(fontSize: 13),
                      ),
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        minimumSize: const Size(0, 36),
                      ),
                    ),
                  ),
                if (_canManageCustomers())
                  IconButton(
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
                  ),
              ],
            );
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
        final outDec = Decimal.tryParse(cust.outstanding ?? '0.00') ?? Decimal.zero;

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
                      _buildDuesOverview(context, cust),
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
                  action: (_canRecordPayments() && outDec > Decimal.zero)
                      ? FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: Colors.deepOrange,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          ),
                          onPressed: () => _openReceivePayment(cust),
                          icon: const Icon(Icons.payment_rounded, size: 16),
                          label: const Text('Receive Payment'),
                        )
                      : null,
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
                            if (item.receiptNo?.isNotEmpty == true) ...[
                              const SizedBox(height: 4),
                              Text(
                                'Receipt: ${item.receiptNo}',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: theme.colorScheme.primary,
                                ),
                              ),
                            ],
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

  Widget _buildDuesOverview(BuildContext context, Customer cust) {
    final theme = Theme.of(context);
    final outstanding = cust.outstanding;
    final myOutstanding = cust.myOutstanding;
    final hasBoth = outstanding != null && myOutstanding != null;
    final differs = hasBoth &&
        (Decimal.tryParse(outstanding.trim()) ?? Decimal.zero) !=
            (Decimal.tryParse(myOutstanding.trim()) ?? Decimal.zero);
    final primaryLabel = differs ? 'Yours' : 'Amount Due';
    final primaryAmount = myOutstanding ?? outstanding ?? '0.00';
    final available = cust.availableCredit;
    final availableDec = available == null ? null : Decimal.tryParse(available.trim());
    final isOverLimit = availableDec != null && availableDec < Decimal.zero;

    Widget row(String label, String? amount, {Color? color, bool primary = false, IconData? icon}) {
      return Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Wrap(
          spacing: 8,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (icon != null)
              Icon(icon, size: 18, color: theme.colorScheme.onSurfaceVariant),
            Text(
              '$label:',
              style: (primary ? theme.textTheme.bodyMedium : theme.textTheme.bodySmall)?.copyWith(
                color: primary ? theme.colorScheme.onSurface : theme.colorScheme.onSurfaceVariant,
                fontWeight: primary ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
            MoneyText(
              amount: amount ?? '—',
              fontSize: primary ? 18 : 14,
              fontWeight: primary ? FontWeight.bold : FontWeight.w600,
              color: color,
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        row(primaryLabel, primaryAmount, color: Colors.deepOrange, primary: true, icon: Icons.account_balance_wallet_outlined),
        if (differs) row('Total', outstanding, color: Colors.deepOrange),
        row('Available Credit', available, color: isOverLimit ? Colors.red.shade700 : theme.colorScheme.primary),
        if (isOverLimit)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Wrap(
              spacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Icon(Icons.warning_amber_rounded, size: 16, color: Colors.red.shade700),
                Text('Over limit by', style: theme.textTheme.bodySmall?.copyWith(color: Colors.red.shade700, fontWeight: FontWeight.w600)),
                MoneyText(amount: availableDec.abs().toString(), fontSize: 13, fontWeight: FontWeight.w700, color: Colors.red.shade700),
              ],
            ),
          ),
        row('Credit Limit', cust.creditLimit, icon: Icons.credit_card_outlined),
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
    Widget? action,
  }) {
    final theme = Theme.of(context);
    return AppCard(
      backgroundColor: color.withValues(alpha: 0.1),
      borderColor: color.withValues(alpha: 0.3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 20, color: color),
              const SizedBox(width: 8),
              Expanded(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  alignment: WrapAlignment.spaceBetween,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    ?action,
                  ],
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
