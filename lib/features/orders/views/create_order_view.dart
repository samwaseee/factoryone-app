// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:decimal/decimal.dart';

import '../../../core/widgets/widgets.dart';
import '../../availability/models/stock_availability.dart';
import '../../customers/models/customer.dart';
import '../../stock/models/warehouse.dart';
import '../controllers/create_order_controller.dart';
import '../models/sales_order.dart';

class CreateOrderView extends StatefulWidget {
  const CreateOrderView({
    super.key,
    this.initialCustomer,
    this.initialWarehouse,
    this.initialAvailability,
    this.controller,
  });

  final Customer? initialCustomer;
  final Warehouse? initialWarehouse;
  final StockAvailability? initialAvailability;
  final CreateOrderController? controller;

  @override
  State<CreateOrderView> createState() => _CreateOrderViewState();
}

class _CreateOrderViewState extends State<CreateOrderView> {
  late final CreateOrderController controller;

  @override
  void initState() {
    super.initState();
    if (Get.isRegistered<CreateOrderController>()) {
      Get.delete<CreateOrderController>(force: true);
    }
    controller = Get.put<CreateOrderController>(
      widget.controller ??
          CreateOrderController(
            initialCustomer: widget.initialCustomer,
            initialWarehouse: widget.initialWarehouse,
            initialAvailability: widget.initialAvailability,
          ),
    );
  }

  void _showCustomerPicker() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => _CustomerPickerSheet(
        onSelected: (customer) {
          controller.selectedCustomer.value = customer;
          Get.back();
        },
        searchFn: controller.searchCustomers,
      ),
    );
  }

  void _showAddProductSheet() {
    if (controller.selectedWarehouse.value == null) {
      Get.snackbar('Warehouse Required', 'Please select a warehouse before adding products.',
          snackPosition: SnackPosition.BOTTOM, backgroundColor: Colors.orange, colorText: Colors.white);
      return;
    }

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => _AddAvailabilityProductSheet(
        searchFn: controller.searchAvailability,
        onAdd: (stockAvail, quantity) {
          final success = controller.addItem(stockAvail, quantity);
          if (success) {
            Get.back();
          }
        },
      ),
    );
  }

  void _submit() async {
    final created = await controller.submitOrder();
    if (created != null) {
      Get.back<SalesOrder>(result: created);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Create Sales Order'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Obx(() {
              final error = controller.errorMessage.value;
              if (error == null || error.isEmpty) {
                return const SizedBox.shrink();
              }
              return Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: theme.colorScheme.errorContainer,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.error_outline_rounded,
                      color: theme.colorScheme.onErrorContainer,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        error,
                        style: TextStyle(
                          color: theme.colorScheme.onErrorContainer,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),

            // Customer Selector
            Text(
              'Customer *',
              style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Obx(() {
              final cust = controller.selectedCustomer.value;
              return InkWell(
                onTap: _showCustomerPicker,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    border: Border.all(color: theme.colorScheme.outlineVariant),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.person_outline_rounded, color: theme.colorScheme.primary),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          cust != null ? cust.name : 'Select Customer',
                          style: cust != null
                              ? theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)
                              : theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.outline),
                        ),
                      ),
                      const Icon(Icons.arrow_drop_down_rounded),
                    ],
                  ),
                ),
              );
            }),

            const SizedBox(height: 16),

            // Warehouse Selector
            Text(
              'Warehouse *',
              style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Obx(() {
              final warehouseList = controller.warehouses;
              final selected = controller.selectedWarehouse.value;

              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                decoration: BoxDecoration(
                  border: Border.all(color: theme.colorScheme.outlineVariant),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<Warehouse>(
                    value: selected,
                    isExpanded: true,
                    hint: const Text('Select Warehouse'),
                    items: warehouseList.map((w) {
                      return DropdownMenuItem<Warehouse>(
                        value: w,
                        child: Text(w.name),
                      );
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) controller.onWarehouseChanged(val);
                    },
                  ),
                ),
              );
            }),

            const SizedBox(height: 24),

            // Items Section Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Order Items',
                  style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                ),
                OutlinedButton.icon(
                  onPressed: _showAddProductSheet,
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Add Product'),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Items List
            Obx(() {
              final itemList = controller.items;
              if (itemList.isEmpty) {
                return Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5)),
                  ),
                  child: Center(
                    child: Column(
                      children: [
                        Icon(Icons.add_shopping_cart_rounded, size: 40, color: theme.colorScheme.outline),
                        const SizedBox(height: 8),
                        Text(
                          'No products added yet.',
                          style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                );
              }

              return ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: itemList.length,
                separatorBuilder: (context, index) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final item = itemList[index];
                  return AppCard(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.availability.productName,
                                    style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                                  ),
                                  Text(
                                    'SKU: ${item.availability.sku} • Price: ${formatMoneyString(item.availability.unitPrice)} / ${item.availability.unit}',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Quantity: ${item.quantity} ${item.availability.unit}',
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: theme.colorScheme.primary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete_outline_rounded, color: Colors.red),
                              onPressed: () => controller.removeItem(index),
                            ),
                          ],
                        ),
                        if (item.isShort && item.shortWarningMessage != null) ...[
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.deepOrange.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.warning_amber_rounded, size: 16, color: Colors.deepOrange),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    item.shortWarningMessage!,
                                    style: const TextStyle(
                                      color: Colors.deepOrange,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  );
                },
              );
            }),

            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Icon(Icons.info_outline_rounded, size: 20, color: theme.colorScheme.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Total is calculated by the server',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),
            TextField(
              controller: controller.noteController,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Order Note (Optional)',
                hintText: 'Delivery instructions, order references...',
                border: OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 28),
            Obx(() {
              final submitting = controller.isSubmitting.value;
              return FilledButton.icon(
                onPressed: submitting ? null : _submit,
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                icon: submitting
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Icon(Icons.check_circle_outline_rounded),
                label: Text(
                  submitting ? 'Creating Order...' : 'Submit Sales Order',
                  style: const TextStyle(fontSize: 16),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}

class _CustomerPickerSheet extends StatefulWidget {
  const _CustomerPickerSheet({
    required this.onSelected,
    required this.searchFn,
  });

  final ValueChanged<Customer> onSelected;
  final Future<List<Customer>> Function(String query) searchFn;

  @override
  State<_CustomerPickerSheet> createState() => _CustomerPickerSheetState();
}

class _CustomerPickerSheetState extends State<_CustomerPickerSheet> {
  List<Customer> _customers = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _search('');
  }

  void _search(String query) async {
    setState(() => _isLoading = true);
    final results = await widget.searchFn(query);
    if (mounted) {
      setState(() {
        _customers = results;
        _isLoading = false;
      });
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
                              onTap: () => widget.onSelected(cust),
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

class _AddAvailabilityProductSheet extends StatefulWidget {
  const _AddAvailabilityProductSheet({
    required this.searchFn,
    required this.onAdd,
  });

  final Future<List<StockAvailability>> Function(String query) searchFn;
  final void Function(StockAvailability stockAvail, String quantity) onAdd;

  @override
  State<_AddAvailabilityProductSheet> createState() => _AddAvailabilityProductSheetState();
}

class _AddAvailabilityProductSheetState extends State<_AddAvailabilityProductSheet> {
  StockAvailability? _selectedStockAvail;
  final _quantityController = TextEditingController(text: '1.000');
  List<StockAvailability> _items = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _search('');
  }

  @override
  void dispose() {
    _quantityController.dispose();
    super.dispose();
  }

  void _search(String query) async {
    setState(() => _isLoading = true);
    final results = await widget.searchFn(query);
    if (mounted) {
      setState(() {
        _items = results;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
        top: 16,
        left: 16,
        right: 16,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Add Product by Availability',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            SearchField(
              hintText: 'Search product by name or SKU...',
              onChanged: _search,
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 220,
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _items.isEmpty
                      ? const EmptyState(
                          title: 'No Stock Items Available',
                          message: 'No active stock items found in this warehouse.',
                        )
                      : ListView.builder(
                          itemCount: _items.length,
                          itemBuilder: (context, index) {
                            final item = _items[index];
                            final isSel = _selectedStockAvail?.productId == item.productId;
                            final isOutOfStock = item.availabilityStatus.toLowerCase().contains('out');

                            return ListTile(
                              selected: isSel,
                              title: Text(item.productName, style: const TextStyle(fontWeight: FontWeight.bold)),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('SKU: ${item.sku} • Price: ${formatMoneyString(item.unitPrice)}'),
                                  Text('Available: ${item.availableQuantity} ${item.unit}',
                                      style: TextStyle(
                                        color: isOutOfStock ? Colors.red : Colors.green.shade800,
                                        fontWeight: FontWeight.w600,
                                      )),
                                ],
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  StatusChip(
                                    status: item.availabilityStatus,
                                    label: item.availabilityStatus.replaceAll('_', ' ').capitalizeFirst,
                                  ),
                                  if (isSel) ...[
                                    const SizedBox(width: 8),
                                    const Icon(Icons.check_circle_rounded, color: Colors.blue),
                                  ],
                                ],
                              ),
                              onTap: () {
                                setState(() {
                                  _selectedStockAvail = item;
                                });
                              },
                            );
                          },
                        ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _quantityController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Quantity *',
                hintText: 'e.g. 2.000',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _selectedStockAvail == null
                    ? null
                    : () {
                        widget.onAdd(_selectedStockAvail!, _quantityController.text.trim());
                      },
                child: const Text('Add Item'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
