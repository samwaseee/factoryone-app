// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/utils/payment_request.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/widgets.dart';
import '../../customers/controllers/customer_list_controller.dart';
import '../../dashboard/controllers/dashboard_controller.dart';
import '../../orders/models/payment.dart';
import '../../orders/repositories/order_repository.dart';

class RecordPaymentSheet extends StatefulWidget {
  const RecordPaymentSheet({
    super.key,
    required this.orderId,
    required this.orderNo,
    required this.outstandingAmount,
    this.onSuccess,
    this.orderRepository,
  });

  final int orderId;
  final String orderNo;
  final String outstandingAmount;
  final ValueChanged<Payment>? onSuccess;
  final OrderRepository? orderRepository;

  @override
  State<RecordPaymentSheet> createState() => _RecordPaymentSheetState();
}

class _RecordPaymentSheetState extends State<RecordPaymentSheet> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _referenceController = TextEditingController();
  String _selectedMethod = 'cash';

  bool _isSubmitting = false;
  String? _errorMessage;

  late final OrderRepository _orderRepository;

  @override
  void initState() {
    super.initState();
    _amountController.text = widget.outstandingAmount;
    if (widget.orderRepository != null) {
      _orderRepository = widget.orderRepository!;
    } else {
      _orderRepository = Get.find<OrderRepository>();
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _referenceController.dispose();
    super.dispose();
  }

  void _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      final payment = await _orderRepository.recordPayment(
        widget.orderId,
        amount: _amountController.text.trim(),
        method: _selectedMethod,
        reference: _referenceController.text.trim(),
      );

      if (mounted) {
        Get.back();
        if (Get.isRegistered<CustomerListController>()) {
          Get.find<CustomerListController>().refreshList();
        }
        if (Get.isRegistered<DashboardController>()) {
          Get.find<DashboardController>().refreshDashboard();
        }
        widget.onSuccess?.call(payment);
        Get.snackbar(
          'Payment Recorded',
          'Successfully received ${formatMoneyString(payment.amount)}. New Outstanding: ${formatMoneyString(payment.outstandingAmount ?? '0.00')}',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.green.shade800,
          colorText: Colors.white,
          duration: const Duration(seconds: 4),
        );
      }
    } catch (e) {
      final apiEx = ApiException.fromDioException(e);
      final message = isUnconfirmedPaymentFailure(apiEx)
          ? unconfirmedPaymentMessage
          : apiEx.message;
      if (mounted) {
        setState(() {
          _errorMessage = message;
          _isSubmitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return PopScope(
      canPop: !_isSubmitting,
      child: Padding(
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
                      'Record Payment',
                      style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded),
                      onPressed: _isSubmitting ? null : () => Get.back(),
                    ),
                  ],
                ),
                Text(
                  'Order: ${widget.orderNo}',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 12),
                AppCard(
                  backgroundColor: Colors.deepOrange.withValues(alpha: 0.1),
                  borderColor: Colors.deepOrange.withValues(alpha: 0.3),
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Outstanding Balance',
                        style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                      ),
                      MoneyText(
                        amount: widget.outstandingAmount,
                        color: Colors.deepOrange,
                        fontSize: 16,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                if (_errorMessage != null) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.errorContainer,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      _errorMessage!,
                      style: TextStyle(color: theme.colorScheme.onErrorContainer),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                TextFormField(
                  controller: _amountController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Payment Amount (BDT) *',
                    hintText: 'e.g. 50000.00',
                    prefixIcon: Icon(Icons.attach_money_rounded),
                    border: OutlineInputBorder(),
                  ),
                  validator: (val) {
                    if (!Validators.isValidPrice(val)) {
                      return 'Please enter a valid positive payment amount (max 2 decimal places, > 0)';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                // ignore: deprecated_member_use
                DropdownButtonFormField<String>(
                  initialValue: _selectedMethod,
                  decoration: const InputDecoration(
                    labelText: 'Payment Method *',
                    prefixIcon: Icon(Icons.account_balance_wallet_outlined),
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'cash', child: Text('Cash')),
                    DropdownMenuItem(value: 'bank', child: Text('Bank Transfer')),
                    DropdownMenuItem(value: 'mobile', child: Text('Mobile Financial Service')),
                  ],
                  onChanged: (val) {
                    if (val != null) setState(() => _selectedMethod = val);
                  },
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _referenceController,
                  decoration: const InputDecoration(
                    labelText: 'Cheque / Transaction Ref. (Optional)',
                    hintText: 'e.g. CHEQUE-9812, TXN-001',
                    prefixIcon: Icon(Icons.receipt_long_outlined),
                    border: OutlineInputBorder(),
                  ),
                ),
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
                    _isSubmitting ? 'Processing Payment...' : 'Record Payment',
                    style: const TextStyle(fontSize: 16),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
