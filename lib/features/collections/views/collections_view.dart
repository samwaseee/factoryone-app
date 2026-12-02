// ignore: deprecated_member_use
import 'package:decimal/decimal.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../customers/models/customer.dart';
import '../../customers/repositories/customer_repository.dart';
import '../../orders/models/payment.dart';
import '../../orders/views/order_detail_view.dart';
import '../controllers/collections_controller.dart';

class CollectionsView extends GetView<CollectionsController> {
  const CollectionsView({super.key});

  static String _formatDateOnly(DateTime dt) {
    return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
  }

  void _showFilterSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) {
        return _CollectionsFilterSheet(controller: controller);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Collections & Payments'),
        actions: [
          Obx(() {
            final active = controller.hasActiveFilters;
            return Stack(
              alignment: Alignment.center,
              children: [
                IconButton(
                  icon: const Icon(Icons.filter_list_rounded),
                  tooltip: 'Filter Collections',
                  onPressed: () => _showFilterSheet(context),
                ),
                if (active)
                  Positioned(
                    right: 10,
                    top: 10,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: AppTheme.errorColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
              ],
            );
          }),
        ],
      ),
      body: Column(
        children: [
          // Active Filter Indicator bar
          Obx(() {
            final active = controller.hasActiveFilters;
            if (!active) return const SizedBox.shrink();
            final custName = controller.filterCustomerName.value;
            final labelText = custName != null && custName.isNotEmpty
                ? 'Filter: $custName'
                : 'Filters active';

            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              color: AppTheme.primaryLight,
              child: Row(
                children: [
                  const Icon(Icons.filter_alt_rounded, size: 16, color: AppTheme.primaryAccent),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      labelText,
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.textPrimary),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: controller.clearFilters,
                    icon: const Icon(Icons.close_rounded, size: 16),
                    label: const Text('Clear'),
                    style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
                  ),
                ],
              ),
            );
          }),
          Expanded(
            child: Obx(() {
              return PagedList<Payment>(
                items: controller.payments,
                isLoading: controller.isLoading.value,
                isMoreLoading: controller.isMoreLoading.value,
                hasMore: controller.hasMore.value,
                errorMessage: controller.errorMessage.value,
                onRefresh: controller.refreshList,
                onLoadMore: controller.loadNextPage,
                onRetry: controller.refreshList,
                emptyTitle: 'No Payments Recorded',
                emptyMessage: 'There are no payment collections to display.',
                emptyIcon: Icons.payments_outlined,
                itemBuilder: (context, payment, index) {
                  return AppCard(
                    onTap: () => Get.to<void>(() => OrderDetailView(orderId: payment.orderId)),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              payment.orderNo ?? 'Order #${payment.orderId}',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: theme.colorScheme.primary,
                              ),
                            ),
                            StatusChip(status: payment.method),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          payment.customerName ?? 'Customer #${payment.customerId}',
                          style: theme.textTheme.bodyLarge?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (payment.reference != null && payment.reference!.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            'Ref: ${payment.reference}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                        if (payment.receiptNo?.isNotEmpty == true) ...[
                          const SizedBox(height: 4),
                          Text(
                            'Receipt: ${payment.receiptNo}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                        ],
                        if (payment.receivedByName != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            'Received by: ${payment.receivedByName}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.outline,
                            ),
                          ),
                        ],
                        const SizedBox(height: 12),
                        const Divider(height: 1),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              _formatDisplayDate(payment.receivedAt),
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.outline,
                              ),
                            ),
                            MoneyText(
                              amount: payment.amount,
                              fontSize: 16,
                              color: Colors.green.shade800,
                            ),
                          ],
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

  String _formatDisplayDate(String? isoString) {
    if (isoString == null || isoString.isEmpty) return '';
    try {
      final dt = DateTime.parse(isoString).toLocal();
      return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return isoString;
    }
  }
}

class _CollectionsFilterSheet extends StatefulWidget {
  const _CollectionsFilterSheet({required this.controller});

  final CollectionsController controller;

  @override
  State<_CollectionsFilterSheet> createState() => _CollectionsFilterSheetState();
}

class _CollectionsFilterSheetState extends State<_CollectionsFilterSheet> {
  DateTime? _fromDate;
  DateTime? _toDate;
  Customer? _selectedCustomer;

  @override
  void initState() {
    super.initState();
    if (widget.controller.filterFrom.value != null &&
        widget.controller.filterFrom.value!.isNotEmpty) {
      _fromDate = DateTime.tryParse(widget.controller.filterFrom.value!);
    }
    if (widget.controller.filterTo.value != null &&
        widget.controller.filterTo.value!.isNotEmpty) {
      _toDate = DateTime.tryParse(widget.controller.filterTo.value!);
    }
    if (widget.controller.filterCustomerId.value != null) {
      _selectedCustomer = Customer(
        id: widget.controller.filterCustomerId.value!,
        name: widget.controller.filterCustomerName.value ??
            'Customer #${widget.controller.filterCustomerId.value}',
        creditLimit: '0.00',
      );
    }
  }

  void _applyQuickRange(String range) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    if (range == 'today') {
      setState(() {
        _fromDate = today;
        _toDate = today;
      });
    } else if (range == 'week') {
      final monday = today.subtract(Duration(days: today.weekday - 1));
      setState(() {
        _fromDate = monday;
        _toDate = today;
      });
    } else if (range == 'month') {
      final firstOfMonth = DateTime(now.year, now.month, 1);
      setState(() {
        _fromDate = firstOfMonth;
        _toDate = today;
      });
    }
  }

  Future<void> _pickDate({required bool isFrom}) async {
    final initial = isFrom
        ? (_fromDate ?? DateTime.now())
        : (_toDate ?? DateTime.now());

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
    );

    if (picked != null) {
      setState(() {
        if (isFrom) {
          _fromDate = picked;
        } else {
          _toDate = picked;
        }
      });
    }
  }

  void _showCustomerPickerSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetCtx) => _CustomerPickerSheet(
        onSelected: (cust) {
          setState(() => _selectedCustomer = cust);
          Navigator.pop(sheetCtx);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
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
            const Text(
              'Filter Collections',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),

            // Quick Date Range Chips
            const Text('Quick Date Ranges', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ActionChip(
                  label: const Text('Today'),
                  onPressed: () => _applyQuickRange('today'),
                ),
                ActionChip(
                  label: const Text('This week'),
                  onPressed: () => _applyQuickRange('week'),
                ),
                ActionChip(
                  label: const Text('This month'),
                  onPressed: () => _applyQuickRange('month'),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Date Pickers Row
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: () => _pickDate(isFrom: true),
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                      decoration: BoxDecoration(
                        border: Border.all(color: AppTheme.borderColor),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('From Date', style: TextStyle(fontSize: 11, color: AppTheme.textSecondary)),
                          const SizedBox(height: 4),
                          Text(
                            _fromDate != null ? CollectionsView._formatDateOnly(_fromDate!) : 'Select Date',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: InkWell(
                    onTap: () => _pickDate(isFrom: false),
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                      decoration: BoxDecoration(
                        border: Border.all(color: AppTheme.borderColor),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('To Date', style: TextStyle(fontSize: 11, color: AppTheme.textSecondary)),
                          const SizedBox(height: 4),
                          Text(
                            _toDate != null ? CollectionsView._formatDateOnly(_toDate!) : 'Select Date',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Customer Picker Button
            const Text('Customer', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            InkWell(
              onTap: _showCustomerPickerSheet,
              borderRadius: BorderRadius.circular(10),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                decoration: BoxDecoration(
                  border: Border.all(color: AppTheme.borderColor),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        _selectedCustomer?.name ?? 'All Customers',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: _selectedCustomer != null ? AppTheme.textPrimary : AppTheme.textSecondary,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (_selectedCustomer != null)
                      IconButton(
                        icon: const Icon(Icons.clear, size: 18),
                        onPressed: () => setState(() => _selectedCustomer = null),
                      )
                    else
                      const Icon(Icons.chevron_right_rounded, size: 20, color: AppTheme.textSecondary),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Action Buttons
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      widget.controller.clearFilters();
                      Navigator.pop(context);
                    },
                    child: const Text('Clear Filters'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: () {
                      final fromStr = _fromDate != null ? CollectionsView._formatDateOnly(_fromDate!) : null;
                      final toStr = _toDate != null ? CollectionsView._formatDateOnly(_toDate!) : null;
                      widget.controller.setFilters(
                        from: fromStr,
                        to: toStr,
                        customerId: _selectedCustomer?.id,
                        customerName: _selectedCustomer?.name,
                      );
                      Navigator.pop(context);
                    },
                    child: const Text('Apply'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _CustomerPickerSheet extends StatefulWidget {
  const _CustomerPickerSheet({required this.onSelected});

  final ValueChanged<Customer> onSelected;

  @override
  State<_CustomerPickerSheet> createState() => _CustomerPickerSheetState();
}

class _CustomerPickerSheetState extends State<_CustomerPickerSheet> {
  final CustomerRepository _repository = CustomerRepository();
  List<Customer> _customers = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _search('');
  }

  void _search(String query) async {
    setState(() => _isLoading = true);
    try {
      final res = await _repository.getCustomers(search: query, limit: 50);
      if (mounted) {
        setState(() {
          _customers = res.items;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
        top: 16,
        left: 16,
        right: 16,
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.75,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Select Customer',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            SearchField(
              hintText: 'Search by name or phone',
              onChanged: _search,
            ),
            const SizedBox(height: 12),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _customers.isEmpty
                      ? const EmptyState(
                          title: 'No Customers Found',
                          message: 'Try adjusting your search query.',
                        )
                      : ListView.separated(
                          itemCount: _customers.length,
                          separatorBuilder: (context, index) => const Divider(height: 1),
                          itemBuilder: (context, index) {
                            final cust = _customers[index];
                            final due = cust.myOutstanding ?? cust.outstanding;
                            final available = cust.availableCredit;
                            final availableDec = available == null ? null : Decimal.tryParse(available.trim());
                            final isOverLimit = availableDec != null && availableDec < Decimal.zero;
                            return ListTile(
                              onTap: () => widget.onSelected(cust),
                              title: Text(cust.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (cust.phone != null && cust.phone!.isNotEmpty)
                                    Text(cust.phone!),
                                  Wrap(
                                    spacing: 12,
                                    runSpacing: 2,
                                    children: [
                                      Text('Due: ${formatMoneyString(due ?? '0.00')}'),
                                      Text(
                                        isOverLimit
                                            ? 'Over limit by ${formatMoneyString(availableDec.abs().toString())}'
                                            : 'Avail: ${available == null ? '—' : formatMoneyString(available)}',
                                        style: TextStyle(
                                          color: isOverLimit ? Colors.red.shade700 : null,
                                          fontWeight: isOverLimit ? FontWeight.w600 : null,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }
}
