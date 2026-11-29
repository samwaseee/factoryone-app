// ignore_for_file: deprecated_member_use, use_build_context_synchronously
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/widgets/widgets.dart';
import '../../stock/models/warehouse.dart';
import '../controllers/adjustment_controller.dart';
import '../models/stock_adjustment.dart';

class AdjustStockSheet extends StatefulWidget {
  const AdjustStockSheet({
    super.key,
    required this.warehouses,
    this.initialWarehouse,
    this.onSuccess,
    this.controller,
  });

  final List<Warehouse> warehouses;
  final Warehouse? initialWarehouse;
  final ValueChanged<String>? onSuccess;
  final AdjustmentController? controller;

  @override
  State<AdjustStockSheet> createState() => _AdjustStockSheetState();
}

class _AdjustStockSheetState extends State<AdjustStockSheet> {
  late final AdjustmentController _controller;
  bool _isLocalController = false;

  @override
  void initState() {
    super.initState();
    if (widget.controller != null) {
      _controller = widget.controller!;
    } else if (Get.isRegistered<AdjustmentController>()) {
      _controller = Get.find<AdjustmentController>();
    } else {
      _controller = Get.put(AdjustmentController());
      _isLocalController = true;
    }

    _controller.initWarehouses(widget.warehouses, widget.initialWarehouse);
    if (_controller.selectedWarehouse.value != null) {
      _controller.searchProducts('');
    }
  }

  @override
  void dispose() {
    if (_isLocalController) {
      Get.delete<AdjustmentController>();
    }
    super.dispose();
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(
            child: Text(value),
          ),
        ],
      ),
    );
  }

  Future<void> _handleSubmit(BuildContext context) async {
    final warehouse = _controller.selectedWarehouse.value;
    final product = _controller.selectedProduct.value;
    if (warehouse == null || product == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const DialogTitleRow(
          icon: Icons.help_outline,
          iconColor: Colors.blue,
          title: 'Confirm Stock Adjustment',
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Please verify the adjustment details before proceeding:',
              style: TextStyle(fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 12),
            _detailRow('Warehouse:', warehouse.name),
            _detailRow('Product:', product.productName),
            _detailRow('Signed Change:', _controller.signedDisplayChange),
            _detailRow('Reason:', _controller.reasonController.text.trim()),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    final result = await _controller.submitAdjustment();
    if (!mounted) return;

    if (result != null) {
      Navigator.pop(context);
      widget.onSuccess?.call(result.balance);
      Get.snackbar(
        'Stock Adjusted',
        result.balance.isNotEmpty
            ? 'Stock adjusted successfully. New balance: ${result.balance}'
            : 'Stock adjusted successfully.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.green.shade800,
        colorText: Colors.white,
        duration: const Duration(seconds: 4),
      );
    } else if (_controller.errorMessage.value != null) {
      // Keep sheet open and display error alert
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const DialogTitleRow(
            icon: Icons.error_outline,
            iconColor: Colors.red,
            title: 'Adjustment Failed',
          ),
          content: Text(_controller.errorMessage.value!),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('OK'),
            ),
          ],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
        top: 16,
        left: 16,
        right: 16,
      ),
      child: SingleChildScrollView(
        child: Obx(() {
          final warehouseList = _controller.warehouses;
          final selectedWh = _controller.selectedWarehouse.value;
          final selectedProd = _controller.selectedProduct.value;
          final currentDir = _controller.direction.value;
          final errorMsg = _controller.errorMessage.value;
          final isSubmitting = _controller.isSubmitting.value;

          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(Icons.tune_rounded, color: theme.colorScheme.primary),
                      const SizedBox(width: 8),
                      Text(
                        'Adjust Stock',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Backend error banner (kept open on error)
              if (errorMsg != null) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.red.shade300),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline, color: Colors.red, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          errorMsg,
                          style: TextStyle(color: Colors.red.shade900, fontWeight: FontWeight.w500),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],

              // Warehouse picker
              const Text('Warehouse *', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              DropdownButtonFormField<Warehouse>(
                value: selectedWh,
                isExpanded: true,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                ),
                hint: const Text('Select warehouse'),
                items: warehouseList.map((w) {
                  return DropdownMenuItem<Warehouse>(
                    value: w,
                    child: Text(w.name),
                  );
                }).toList(),
                onChanged: (w) {
                  _controller.onWarehouseChanged(w);
                  if (w != null) {
                    _controller.searchProducts('');
                  }
                },
              ),
              const SizedBox(height: 16),

              // Product Search / Selector
              const Text('Product *', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              if (selectedProd == null) ...[
                SearchField(
                  hintText: 'Search product by name or SKU...',
                  onChanged: (q) => _controller.searchProducts(q),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 180,
                  child: _controller.isProductSearchLoading.value
                      ? const Center(child: CircularProgressIndicator())
                      : _controller.productSearchResults.isEmpty
                          ? const EmptyState(
                              title: 'No Products Found',
                              message: 'No products in this warehouse match your search.',
                            )
                          : ListView.builder(
                              itemCount: _controller.productSearchResults.length,
                              itemBuilder: (context, index) {
                                final item = _controller.productSearchResults[index];
                                return ListTile(
                                  dense: true,
                                  title: Text(
                                    item.productName,
                                    style: const TextStyle(fontWeight: FontWeight.bold),
                                  ),
                                  subtitle: Text(
                                    'SKU: ${item.sku} • In Stock: ${item.availableQuantity} ${item.unit}',
                                  ),
                                  trailing: StatusChip(status: item.availabilityStatus),
                                  onTap: () => _controller.selectProduct(item),
                                );
                              },
                            ),
                ),
              ] else ...[
                AppCard(
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primaryContainer,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(
                          Icons.inventory_2_outlined,
                          color: theme.colorScheme.onPrimaryContainer,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              selectedProd.productName,
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'SKU: ${selectedProd.sku} • Current Stock: ${selectedProd.availableQuantity} ${selectedProd.unit}',
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close),
                        tooltip: 'Change product',
                        onPressed: () {
                          _controller.selectProduct(null);
                          _controller.searchProducts('');
                        },
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 16),

              // Direction Control
              const Text('Direction *', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              SegmentedButton<AdjustmentDirection>(
                segments: const [
                  ButtonSegment(
                    value: AdjustmentDirection.increase,
                    label: Text('Increase (+)'),
                    icon: Icon(Icons.add),
                  ),
                  ButtonSegment(
                    value: AdjustmentDirection.decrease,
                    label: Text('Decrease (-)'),
                    icon: Icon(Icons.remove),
                  ),
                ],
                selected: {currentDir},
                onSelectionChanged: (set) {
                  _controller.setDirection(set.first);
                },
              ),
              const SizedBox(height: 16),

              // Quantity Field
              const Text('Quantity *', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              TextField(
                controller: _controller.quantityController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  hintText: 'e.g. 1.000',
                  border: const OutlineInputBorder(),
                  suffixText: selectedProd?.unit ?? '',
                  helperText: 'Positive quantity (up to 3 decimal places)',
                ),
              ),
              const SizedBox(height: 12),

              // Live Preview: "Current X -> New Y" computed with Decimal
              if (selectedProd != null) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: _controller.isBelowZeroBalance
                        ? Colors.red.shade50
                        : theme.colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: _controller.isBelowZeroBalance
                          ? Colors.red.shade300
                          : theme.colorScheme.outlineVariant,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _controller.previewText,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: _controller.isBelowZeroBalance
                              ? Colors.red.shade900
                              : theme.colorScheme.onSurface,
                        ),
                      ),
                      if (_controller.isBelowZeroBalance) ...[
                        const SizedBox(height: 4),
                        Text(
                          'Stock cannot decrease below 0. Available: ${selectedProd.availableQuantity} ${selectedProd.unit}',
                          style: TextStyle(
                            color: Colors.red.shade700,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // Reason Field
              const Text('Reason *', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              TextField(
                controller: _controller.reasonController,
                minLines: 1,
                maxLines: 3,
                decoration: const InputDecoration(
                  hintText: 'Minimum 3 characters (e.g. Cycle count correction)',
                  border: OutlineInputBorder(),
                  helperText: 'Required (min 3 chars)',
                ),
              ),
              const SizedBox(height: 20),

              // Submit Button
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _controller.canSubmit && !isSubmitting
                      ? () => _handleSubmit(context)
                      : null,
                  child: isSubmitting
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Submit Adjustment'),
                ),
              ),
            ],
          );
        }),
      ),
    );
  }
}
