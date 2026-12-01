import 'package:decimal/decimal.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/utils/validators.dart';
import '../../../core/widgets/widgets.dart';
import '../../customers/controllers/customer_list_controller.dart';
import '../../dashboard/controllers/dashboard_controller.dart';
import '../controllers/receive_payment_controller.dart';
import '../models/receipt.dart';

class ReceivePaymentSheet extends StatefulWidget {
  const ReceivePaymentSheet({
    super.key,
    required this.customerId,
    required this.customerName,
    required this.initialOutstanding,
    this.controller,
    this.onSuccess,
  });

  final int customerId;
  final String customerName;
  final String initialOutstanding;
  final ReceivePaymentController? controller;
  final ValueChanged<ReceiptResult>? onSuccess;

  @override
  State<ReceivePaymentSheet> createState() => _ReceivePaymentSheetState();
}

class _ReceivePaymentSheetState extends State<ReceivePaymentSheet> {
  late final ReceivePaymentController _controller;
  bool _isInternalController = false;
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _referenceController = TextEditingController();
  final _noteController = TextEditingController();
  String _selectedMethod = 'cash';

  @override
  void initState() {
    super.initState();
    if (widget.controller != null) {
      _controller = widget.controller!;
    } else {
      _controller = Get.put(ReceivePaymentController());
      _isInternalController = true;
    }
    _controller.fetchOpenOrders(widget.customerId);
    _amountController.text = widget.initialOutstanding;
    _amountController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _amountController.dispose();
    _referenceController.dispose();
    _noteController.dispose();
    if (_isInternalController) {
      Get.delete<ReceivePaymentController>();
    }
    super.dispose();
  }

  void _fillFullBalance() {
    _amountController.text = _controller.totalOutstanding.value;
  }

  bool _isAmountValid(String val) {
    final trimmed = val.trim();
    if (trimmed.isEmpty) return false;
    final regex = RegExp(r'^\d{1,12}(\.\d{1,2})?$');
    if (!regex.hasMatch(trimmed)) return false;
    final dec = Decimal.tryParse(trimmed);
    if (dec == null || dec <= Decimal.zero) return false;
    final totalOut = Decimal.tryParse(_controller.totalOutstanding.value.trim()) ?? Decimal.zero;
    if (dec > totalOut) return false;
    return true;
  }

  void _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final amountStr = _amountController.text.trim();
    final amountDec = Decimal.tryParse(amountStr) ?? Decimal.zero;
    final totalOutDec = Decimal.tryParse(_controller.totalOutstanding.value.trim()) ?? Decimal.zero;

    if (amountDec > totalOutDec) {
      Get.snackbar(
        'Exceeds Balance',
        'Receipt amount exceeds the open balance (${_controller.totalOutstanding.value})',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red.shade800,
        colorText: Colors.white,
      );
      return;
    }

    final preview = _controller.computePreview(amountStr);
    final affectedCount = preview.items.where((item) => item.applied > Decimal.zero).length;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirm Receipt Allocation'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Customer: ${widget.customerName}'),
            Text('Amount: ${formatMoneyString(amountStr)}'),
            Text('Method: ${formatPaymentMethod(_selectedMethod)}'),
            Text('Orders Affected: $affectedCount'),
            if (_referenceController.text.trim().isNotEmpty)
              Text('Cheque / Transaction Ref: ${_referenceController.text.trim()}'),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Confirm & Allocate')),
        ],
      ),
    );

    if (confirm != true) return;

    final result = await _controller.submitReceipt(
      widget.customerId,
      amount: amountStr,
      method: _selectedMethod,
      reference: _referenceController.text.trim(),
      note: _noteController.text.trim(),
    );

    if (!mounted) return;

    if (result != null) {
      Get.back();
      if (Get.isRegistered<CustomerListController>()) {
        Get.find<CustomerListController>().refreshList();
      }
      if (Get.isRegistered<DashboardController>()) {
        Get.find<DashboardController>().refreshDashboard();
      }
      widget.onSuccess?.call(result);
      _showSuccessDialog(result);
    } else {
      if (_controller.conflictOpenBalance.value != null) {
        showDialog<void>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Balance Changed'),
            content: Text(
              'The balance changed. Refresh and try again.\nOpen Balance: ${formatMoneyString(_controller.conflictOpenBalance.value)}\nRequested: ${formatMoneyString(_controller.conflictRequested.value)}',
            ),
            actions: [
              FilledButton(
                onPressed: () {
                  Navigator.pop(context);
                  _controller.fetchOpenOrders(widget.customerId);
                },
                child: const Text('Refresh & Retry'),
              ),
            ],
          ),
        );
      }
    }
  }

  void _showSuccessDialog(ReceiptResult result) {
    Get.dialog<void>(
      AlertDialog(
        title: const DialogTitleRow(
          icon: Icons.check_circle_rounded,
          iconColor: Colors.green,
          title: 'Receipt Created Successfully',
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildDialogField('Receipt No:', result.receipt.receiptNo),
                const SizedBox(height: 8),
                _buildDialogField('Amount:', formatMoneyString(result.receipt.amount)),
                const SizedBox(height: 8),
                _buildDialogField('Method:', formatPaymentMethod(result.receipt.method)),
                if (result.receipt.reference != null && result.receipt.reference!.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  _buildDialogField('Cheque / Transaction Ref:', result.receipt.reference!),
                ],
                const SizedBox(height: 12),
                const Text('Allocations:', style: TextStyle(fontWeight: FontWeight.bold)),
                const Divider(),
                ...result.allocations.map((a) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Order: ${a.orderNo}', style: const TextStyle(fontWeight: FontWeight.bold)),
                          Text(
                            'Applied: ${formatMoneyString(a.applied)}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          Text(
                            'Outstanding After: ${formatMoneyString(a.orderOutstandingAfter)}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    )),
                const SizedBox(height: 8),
                _buildDialogField(
                  'Remaining Outstanding:',
                  formatMoneyString(result.customerOutstandingAfter),
                ),
              ],
            ),
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Get.back(),
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }

  Widget _buildDialogField(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.grey)),
        const SizedBox(height: 2),
        Text(value, style: const TextStyle(fontSize: 16)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Obx(() {
      final isSubmitting = _controller.isSubmitting.value;

      return PopScope(
        canPop: !isSubmitting,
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
                      Expanded(
                        child: Text(
                          'Receive Payment (Receipt)',
                          style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: isSubmitting ? null : () => Get.back(),
                      ),
                    ],
                  ),
                  Text(
                    'Customer: ${widget.customerName}',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 12),
                  AppCard(
                    backgroundColor: Colors.deepOrange.withValues(alpha: 0.1),
                    borderColor: Colors.deepOrange.withValues(alpha: 0.3),
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Total Open Balance',
                          style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 4),
                        MoneyText(
                          amount: _controller.totalOutstanding.value,
                          color: Colors.deepOrange,
                          fontSize: 16,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (_controller.errorMessage.value != null && _controller.conflictOpenBalance.value == null)
                    Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.errorContainer,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        _controller.errorMessage.value!,
                        style: TextStyle(color: theme.colorScheme.onErrorContainer),
                      ),
                    ),
                  if (_controller.isLoading.value)
                    const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator()))
                  else if (_controller.openOrders.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 24),
                      child: EmptyState(
                        title: 'No Open Orders',
                        message: 'No open orders to collect against.',
                        icon: Icons.receipt_long_outlined,
                      ),
                    )
                  else
                    ..._buildFormContent(theme, isSubmitting),
                ],
              ),
            ),
          ),
        ),
      );
    });
  }

  List<Widget> _buildFormContent(ThemeData theme, bool isSubmitting) {
    final preview = _controller.computePreview(_amountController.text);
    final totalOutDec = Decimal.tryParse(_controller.totalOutstanding.value) ?? Decimal.zero;
    final enteredDec = Decimal.tryParse(_amountController.text.trim()) ?? Decimal.zero;
    final isExceeding = enteredDec > totalOutDec;
    final isValidAmount = _isAmountValid(_amountController.text);

    return [
      Row(
        children: [
          Expanded(
            child: TextFormField(
              controller: _amountController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Receipt Amount (BDT) *',
                hintText: 'e.g. 142500.00',
                prefixIcon: Icon(Icons.attach_money_rounded),
                border: OutlineInputBorder(),
              ),
              validator: (val) {
                if (!Validators.isValidPrice(val)) {
                  return 'Please enter a valid positive amount (> 0, max 2 decimals)';
                }
                return null;
              },
            ),
          ),
          const SizedBox(width: 8),
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
            ),
            onPressed: _fillFullBalance,
            child: const Text('Pay full'),
          ),
        ],
      ),
      if (isExceeding) ...[
        const SizedBox(height: 6),
        Text(
          'Receipt exceeds the open balance (${formatMoneyString(_controller.totalOutstanding.value)})',
          style: TextStyle(color: theme.colorScheme.error, fontSize: 12, fontWeight: FontWeight.bold),
        ),
      ],
      const SizedBox(height: 16),
      // ignore: deprecated_member_use
      DropdownButtonFormField<String>(
        initialValue: _selectedMethod,
        isExpanded: true,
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
          hintText: 'e.g. TXN-001',
          prefixIcon: Icon(Icons.receipt_long_outlined),
          border: OutlineInputBorder(),
        ),
      ),
      const SizedBox(height: 16),
      TextField(
        controller: _noteController,
        decoration: const InputDecoration(
          labelText: 'Note (Optional)',
          hintText: 'Additional collection notes',
          prefixIcon: Icon(Icons.note_outlined),
          border: OutlineInputBorder(),
        ),
      ),
      const SizedBox(height: 20),
      Text(
        'Live Allocation Preview',
        style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
      ),
      const SizedBox(height: 8),
      Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: theme.colorScheme.outlineVariant),
        ),
        child: Column(
          children: preview.items.map((item) {
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Order: ${item.orderNo}', style: const TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 2),
                  Text(
                    'Outstanding: ${formatMoneyString(item.outstanding.toStringAsFixed(2))}',
                    style: theme.textTheme.bodySmall,
                  ),
                  Text(
                    'Applied: ${formatMoneyString(item.applied.toStringAsFixed(2))}',
                    style: TextStyle(fontWeight: FontWeight.bold, color: Colors.green.shade800),
                  ),
                  Text(
                    'New Out: ${formatMoneyString(item.outstandingAfter.toStringAsFixed(2))}',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            );
          }).toList(),
        ),
      ),
      const SizedBox(height: 24),
      FilledButton.icon(
        onPressed: (!isSubmitting && isValidAmount && !isExceeding) ? _submit : null,
        style: FilledButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 16),
        ),
        icon: isSubmitting
            ? const SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
              )
            : const Icon(Icons.check_circle_rounded),
        label: Text(
          isSubmitting ? 'Recording Receipt...' : 'Record Receipt & Allocate',
          style: const TextStyle(fontSize: 16),
        ),
      ),
    ];
  }
}

Future<void> showReceivePaymentSheet(
  BuildContext context, {
  required int customerId,
  required String customerName,
  required String initialOutstanding,
  ReceivePaymentController? controller,
  ValueChanged<ReceiptResult>? onSuccess,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    isDismissible: false,
    enableDrag: false,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (context) => ReceivePaymentSheet(
      customerId: customerId,
      customerName: customerName,
      initialOutstanding: initialOutstanding,
      controller: controller,
      onSuccess: onSuccess,
    ),
  );
}
