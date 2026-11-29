// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/widgets/widgets.dart';
import '../../availability/models/stock_availability.dart';
import '../../stock/models/warehouse.dart';
import '../controllers/create_transfer_controller.dart';
import '../models/stock_transfer.dart';

class CreateTransferView extends StatefulWidget {
  const CreateTransferView({super.key});

  @override
  State<CreateTransferView> createState() => _CreateTransferViewState();
}

class _CreateTransferViewState extends State<CreateTransferView> {
  late final CreateTransferController controller;

  @override
  void initState() {
    super.initState();
    controller = Get.put(CreateTransferController());
  }

  void _showAddProductSheet() {
    if (controller.sourceWarehouse.value == null) {
      Get.snackbar('Source Warehouse Required', 'Please select a source warehouse first.',
          snackPosition: SnackPosition.BOTTOM, backgroundColor: Colors.orange, colorText: Colors.white);
      return;
    }

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => _AddTransferProductSheet(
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
    final created = await controller.submitTransfer();
    if (created != null) {
      Get.back<StockTransfer>(result: created);
    } else if (mounted && controller.lastShortages.value != null && controller.lastShortages.value!.isNotEmpty) {
      showDialog<void>(
        context: context,
        builder: (context) => ShortagesDialog(
          message: controller.errorMessage.value ?? 'Insufficient stock for stock transfer',
          shortages: controller.lastShortages.value!,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Request Stock Transfer'),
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
                        style: TextStyle(color: theme.colorScheme.onErrorContainer),
                      ),
                    ),
                  ],
                ),
              );
            }),

            // Source Warehouse Selector
            Text(
              'Source Warehouse *',
              style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Obx(() {
              final warehouseList = controller.warehouses;
              final selected = controller.sourceWarehouse.value;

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
                    hint: const Text('Select Source Warehouse'),
                    items: warehouseList.map((w) {
                      return DropdownMenuItem<Warehouse>(
                        value: w,
                        child: Text(w.name),
                      );
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) controller.onSourceWarehouseChanged(val);
                    },
                  ),
                ),
              );
            }),

            const SizedBox(height: 16),

            // Destination Warehouse Selector
            Text(
              'Destination Warehouse *',
              style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Obx(() {
              final warehouseList = controller.warehouses;
              final selected = controller.destinationWarehouse.value;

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
                    hint: const Text('Select Destination Warehouse'),
                    items: warehouseList.map((w) {
                      return DropdownMenuItem<Warehouse>(
                        value: w,
                        child: Text(w.name),
                      );
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) controller.destinationWarehouse.value = val;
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
                  'Transfer Items',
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
                        Icon(Icons.local_shipping_outlined, size: 40, color: theme.colorScheme.outline),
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
                                    'SKU: ${item.availability.sku}',
                                    style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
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
            TextField(
              controller: controller.noteController,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Transfer Note (Optional)',
                hintText: 'Reason for transfer, dispatch details...',
                border: OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 28),
            Obx(() {
              final submitting = controller.isSubmitting.value;
              final hasShortage = controller.items.any((i) => i.isShort);
              return FilledButton.icon(
                onPressed: (submitting || hasShortage) ? null : _submit,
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
                  submitting ? 'Submitting Transfer...' : 'Submit Transfer Request',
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

class _AddTransferProductSheet extends StatefulWidget {
  const _AddTransferProductSheet({
    required this.searchFn,
    required this.onAdd,
  });

  final Future<List<StockAvailability>> Function(String query) searchFn;
  final void Function(StockAvailability stockAvail, String quantity) onAdd;

  @override
  State<_AddTransferProductSheet> createState() => _AddTransferProductSheetState();
}

class _AddTransferProductSheetState extends State<_AddTransferProductSheet> {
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
              'Add Product to Transfer',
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
                          message: 'No stock available in source warehouse matching search.',
                        )
                      : ListView.builder(
                          itemCount: _items.length,
                          itemBuilder: (context, index) {
                            final item = _items[index];
                            final isSel = _selectedStockAvail?.productId == item.productId;
                            return ListTile(
                              selected: isSel,
                              title: Text(item.productName, style: const TextStyle(fontWeight: FontWeight.bold)),
                              subtitle: Text('SKU: ${item.sku} • Available: ${item.availableQuantity} ${item.unit}'),
                              trailing: StatusChip(status: item.availabilityStatus),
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
