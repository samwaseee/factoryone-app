import 'package:decimal/decimal.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/constants/permissions.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/controllers/auth_controller.dart';
import '../../collections/views/record_payment_sheet.dart';
import '../controllers/order_detail_controller.dart';
import '../controllers/order_list_controller.dart';
import '../models/order_payment_payload.dart';

class OrderDetailView extends StatefulWidget {
  const OrderDetailView({
    super.key,
    required this.orderId,
  });

  final int orderId;

  @override
  State<OrderDetailView> createState() => _OrderDetailViewState();
}

class _OrderDetailViewState extends State<OrderDetailView> {
  late final OrderDetailController controller;

  @override
  void initState() {
    super.initState();
    controller = Get.put(OrderDetailController());
    controller.fetchOrderDetails(widget.orderId);
  }

  bool _canRecordPayments() {
    final authController = Get.find<AuthController>();
    final role = authController.currentUser.value?.role;
    return role != null && Permissions.canRecordPayments(role);
  }

  void _confirmOrder() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => _ConfirmOrderSheet(
        orderTotal: controller.order.value?.totalAmount ?? '0.00',
        onConfirm: (initialPayment) async {
          final apiEx = await controller.confirmOrder(body: initialPayment);
          if (apiEx == null) {
            if (Get.isRegistered<OrderListController>()) {
              Get.find<OrderListController>().refreshList();
            }
          }
          if (apiEx != null && mounted) {
            _handleConflictError(apiEx);
          }
          return apiEx;
        },
      ),
    );
  }

  void _cancelOrder() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancel Sales Order?'),
        content: const Text('Are you sure you want to cancel this order? This action cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Back')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Cancel Order'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    final apiEx = await controller.cancelOrder();
    if (apiEx != null && mounted) {
      _handleConflictError(apiEx);
    } else if (Get.isRegistered<OrderListController>()) {
      Get.find<OrderListController>().refreshList();
    }
  }

  void _openRecordPaymentSheet() {
    final order = controller.order.value;
    if (order == null) return;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => RecordPaymentSheet(
        orderId: order.id,
        orderNo: order.orderNo,
        outstandingAmount: order.outstandingAmount ?? order.totalAmount,
        onSuccess: (payment) async {
          await controller.fetchOrderDetails(widget.orderId);
          if (Get.isRegistered<OrderListController>()) {
            Get.find<OrderListController>().refreshList();
          }
        },
      ),
    );
  }

  void _handleConflictError(ApiException apiEx) {
    final data = apiEx.data;

    // Shortages 409 Payload
    if (data is Map<String, dynamic> && data.containsKey('shortages')) {
      final rawShortages = data['shortages'] as List? ?? [];
      final shortages = rawShortages.whereType<Map<String, dynamic>>().toList();

      showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.inventory_2_outlined, color: Colors.red),
              SizedBox(width: 8),
              Text('Insufficient Stock'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(apiEx.message),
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

    // Credit Limit Exceeded 409 Payload
    if (data is Map<String, dynamic> && data.containsKey('credit_limit')) {
      showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.credit_card_off_outlined, color: Colors.red),
              SizedBox(width: 8),
              Text('Credit Limit Exceeded'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(apiEx.message),
              const SizedBox(height: 12),
              Text('Credit Limit: ৳ ${data['credit_limit']}'),
              Text('Current Outstanding: ৳ ${data['outstanding']}'),
              Text('Order Total: ৳ ${data['order_total']}'),
              const SizedBox(height: 12),
              const Text(
                'Hint: Collecting payment now or reducing order total can resolve this credit limit restriction.',
                style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blue),
              ),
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

    // Generic error alert
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Action Failed'),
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
        title: const Text('Order Details'),
      ),
      body: Obx(() {
        if (controller.isLoading.value) {
          return const Center(child: CircularProgressIndicator());
        }

        if (controller.errorMessage.value != null) {
          return ErrorState(
            message: controller.errorMessage.value!,
            onRetry: () => controller.fetchOrderDetails(widget.orderId),
          );
        }

        final order = controller.order.value;
        if (order == null) {
          return const EmptyState(
            title: 'Order Not Found',
            message: 'Sales order details could not be retrieved.',
          );
        }

        final isDraft = order.status.toLowerCase() == 'draft';
        final isConfirmed = order.status.toLowerCase() == 'confirmed';

        final rawPaid = (order.paidAmount ?? '0.00').trim();
        final canCancelConfirmed = isConfirmed && (rawPaid == '0.00' || rawPaid == '0');

        return RefreshIndicator(
          onRefresh: controller.refreshDetails,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Order Header Card
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            order.orderNo,
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                          StatusChip(status: order.status),
                        ],
                      ),
                      const SizedBox(height: 12),
                      const Divider(),
                      const SizedBox(height: 8),
                      Text(
                        'Customer: ${order.customerName ?? 'ID #${order.customerId}'}',
                        style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Warehouse: ${order.warehouseName ?? 'ID #${order.warehouseId}'}',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      if (order.note != null && order.note!.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          'Note: ${order.note}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontStyle: FontStyle.italic,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // Line Items Section Header & Check Availability Button
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Order Line Items',
                      style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    if (isDraft)
                      OutlinedButton.icon(
                        onPressed: controller.isCheckingAvailability.value ? null : controller.checkLineAvailability,
                        icon: controller.isCheckingAvailability.value
                            ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
                            : const Icon(Icons.refresh_rounded, size: 16),
                        label: const Text('Check availability'),
                      ),
                  ],
                ),
                const SizedBox(height: 8),

                if (order.items != null && order.items!.isNotEmpty)
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: order.items!.length,
                    separatorBuilder: (context, index) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final item = order.items![index];
                      final avail = controller.lineAvailability[item.productId];
                      final isShort = controller.isItemShort(item.productId, item.quantity);

                      return AppCard(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Text(
                                        item.productName ?? 'Product #${item.productId}',
                                        style: theme.textTheme.titleSmall?.copyWith(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      if (avail != null) ...[
                                        const SizedBox(width: 8),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: isShort ? Colors.red.withValues(alpha: 0.15) : Colors.green.withValues(alpha: 0.15),
                                            borderRadius: BorderRadius.circular(6),
                                          ),
                                          child: Text(
                                            isShort ? 'Short (${avail.availableQuantity})' : 'OK (${avail.availableQuantity})',
                                            style: TextStyle(
                                              color: isShort ? Colors.red.shade800 : Colors.green.shade800,
                                              fontSize: 10,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                  Text(
                                    '${item.quantity} ${item.unit ?? ''} × ৳ ${item.unitPrice}',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            MoneyText(
                              amount: item.lineTotal,
                              fontSize: 15,
                              color: theme.colorScheme.onSurface,
                            ),
                          ],
                        ),
                      );
                    },
                  )
                else
                  const EmptyState(
                    title: 'No Line Items',
                    message: 'This order has no line items.',
                  ),

                const SizedBox(height: 20),

                // Totals Card
                AppCard(
                  backgroundColor: theme.colorScheme.surfaceContainerHigh,
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Order Total', style: theme.textTheme.titleSmall),
                          MoneyText(amount: order.totalAmount, fontSize: 18),
                        ],
                      ),
                      if (order.paidAmount != null) ...[
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('Paid Amount', style: theme.textTheme.bodyMedium?.copyWith(color: Colors.green.shade800)),
                            MoneyText(amount: order.paidAmount, color: Colors.green.shade800),
                          ],
                        ),
                      ],
                      if (order.outstandingAmount != null) ...[
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('Outstanding Balance', style: theme.textTheme.bodyMedium?.copyWith(color: Colors.deepOrange)),
                            MoneyText(amount: order.outstandingAmount, color: Colors.deepOrange, fontSize: 16),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // Action Buttons
                Obx(() {
                  final isBusy = controller.isActionLoading.value;
                  if (isBusy) {
                    return const Center(
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: CircularProgressIndicator(),
                      ),
                    );
                  }

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (isDraft) ...[
                        FilledButton.icon(
                          onPressed: _confirmOrder,
                          icon: const Icon(Icons.check_rounded),
                          label: const Text('Confirm Order'),
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
                          onPressed: _cancelOrder,
                          icon: const Icon(Icons.cancel_outlined),
                          label: const Text('Cancel Order'),
                        ),
                      ] else if (isConfirmed) ...[
                        if (_canRecordPayments()) ...[
                          FilledButton.icon(
                            style: FilledButton.styleFrom(backgroundColor: Colors.green.shade700),
                            onPressed: _openRecordPaymentSheet,
                            icon: const Icon(Icons.payment_rounded),
                            label: const Text('Record Payment'),
                          ),
                          const SizedBox(height: 12),
                        ],
                        if (canCancelConfirmed) ...[
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
                            onPressed: _cancelOrder,
                            icon: const Icon(Icons.cancel_outlined),
                            label: const Text('Cancel Order'),
                          ),
                        ],
                      ],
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
}

class _ConfirmOrderSheet extends StatefulWidget {
  const _ConfirmOrderSheet({
    required this.orderTotal,
    required this.onConfirm,
  });

  final String orderTotal;
  final Future<ApiException?> Function(Map<String, dynamic>? initialPayment) onConfirm;

  @override
  State<_ConfirmOrderSheet> createState() => _ConfirmOrderSheetState();
}

class _ConfirmOrderSheetState extends State<_ConfirmOrderSheet> {
  final _formKey = GlobalKey<FormState>();
  bool _collectPayment = false;
  final _amountController = TextEditingController();
  final _referenceController = TextEditingController();
  String _selectedMethod = 'cash';
  bool _isSubmitting = false;

  @override
  void dispose() {
    _amountController.dispose();
    _referenceController.dispose();
    super.dispose();
  }

  void _submit() async {
    if (_collectPayment) {
      if (!_formKey.currentState!.validate()) return;
    }

    final paymentPayload = buildConfirmPayload(
      collectPayment: _collectPayment,
      amount: _amountController.text,
      method: _selectedMethod,
      reference: _referenceController.text,
    );

    setState(() => _isSubmitting = true);
    final apiEx = await widget.onConfirm(paymentPayload);
    if (!mounted) return;

    if (apiEx != null) {
      setState(() => _isSubmitting = false);
    } else {
      Get.back();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
        top: 20,
        left: 20,
        right: 20,
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Confirm Order',
                    style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: _isSubmitting ? null : () => Get.back(),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              AppCard(
                backgroundColor: theme.colorScheme.surfaceContainerHighest,
                padding: const EdgeInsets.all(12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Order Total', style: TextStyle(fontWeight: FontWeight.bold)),
                    MoneyText(amount: widget.orderTotal, fontSize: 16, color: theme.colorScheme.primary),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              SwitchListTile(
                title: const Text('Collect payment now', style: TextStyle(fontWeight: FontWeight.bold)),
                subtitle: const Text('Optional initial payment upon order confirmation'),
                value: _collectPayment,
                onChanged: _isSubmitting
                    ? null
                    : (val) {
                        setState(() {
                          _collectPayment = val;
                          if (val && _amountController.text.isEmpty) {
                            _amountController.text = widget.orderTotal;
                          }
                        });
                      },
              ),
              if (_collectPayment) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _amountController,
                        enabled: !_isSubmitting,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(
                          labelText: 'Payment Amount (BDT) *',
                          hintText: 'e.g. 50000.00',
                          border: OutlineInputBorder(),
                        ),
                        validator: (val) {
                          if (!_collectPayment) return null;
                          if (!Validators.isValidPrice(val)) {
                            return 'Enter a valid positive amount (> 0)';
                          }
                          try {
                            final amt = Decimal.parse(val!.trim());
                            final total = Decimal.parse(widget.orderTotal.trim());
                            if (amt > total) {
                              return 'Amount cannot exceed order total (${widget.orderTotal})';
                            }
                          } catch (_) {
                            return 'Invalid amount';
                          }
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton(
                      onPressed: _isSubmitting
                          ? null
                          : () {
                              setState(() {
                                _amountController.text = widget.orderTotal;
                              });
                            },
                      child: const Text('Pay full'),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                // ignore: deprecated_member_use
                DropdownButtonFormField<String>(
                  initialValue: _selectedMethod,
                  decoration: const InputDecoration(
                    labelText: 'Payment Method *',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'cash', child: Text('Cash')),
                    DropdownMenuItem(value: 'bank', child: Text('Bank Transfer')),
                    DropdownMenuItem(value: 'mobile', child: Text('Mobile Financial Service')),
                  ],
                  onChanged: _isSubmitting
                      ? null
                      : (val) {
                          if (val != null) setState(() => _selectedMethod = val);
                        },
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _referenceController,
                  enabled: !_isSubmitting,
                  decoration: const InputDecoration(
                    labelText: 'Reference / Receipt No. (Optional)',
                    hintText: 'e.g. TXN-001',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: _isSubmitting ? null : _submit,
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                icon: _isSubmitting
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Icon(Icons.check_circle_rounded),
                label: Text(
                  _isSubmitting ? 'Confirming Order...' : 'Confirm Order',
                  style: const TextStyle(fontSize: 16),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
