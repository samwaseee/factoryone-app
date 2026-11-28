import 'package:decimal/decimal.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/widgets/widgets.dart';
import '../../products/models/product.dart';
import '../../products/repositories/product_repository.dart';
import '../models/warehouse.dart';
import '../repositories/stock_repository.dart';

class ReceiveStockSheet extends StatefulWidget {
  const ReceiveStockSheet({
    super.key,
    required this.warehouses,
    required this.onSuccess,
  });

  final List<Warehouse> warehouses;
  final VoidCallback onSuccess;

  @override
  State<ReceiveStockSheet> createState() => _ReceiveStockSheetState();
}

class _ReceiveStockSheetState extends State<ReceiveStockSheet> {
  final _formKey = GlobalKey<FormState>();
  Warehouse? _selectedWarehouse;
  Product? _selectedProduct;
  final _quantityController = TextEditingController();
  final _noteController = TextEditingController();

  bool _isSubmitting = false;
  String? _errorMessage;

  final _quantityRegex = RegExp(r'^\d+(\.\d{1,3})?$');
  final StockRepository _stockRepository = Get.find<StockRepository>();
  final ProductRepository _productRepository = Get.find<ProductRepository>();

  @override
  void initState() {
    super.initState();
    if (widget.warehouses.isNotEmpty) {
      _selectedWarehouse = widget.warehouses.first;
    }
  }

  @override
  void dispose() {
    _quantityController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedWarehouse == null) {
      setState(() => _errorMessage = 'Please select a warehouse');
      return;
    }
    if (_selectedProduct == null) {
      setState(() => _errorMessage = 'Please select a product');
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      final response = await _stockRepository.receiveStockRaw(
        warehouseId: _selectedWarehouse!.id,
        productId: _selectedProduct!.id,
        quantity: _quantityController.text.trim(),
        note: _noteController.text.trim(),
      );

      if (mounted) {
        Get.back();
        widget.onSuccess();
        final balance = response['balance']?.toString() ?? '';
        Get.snackbar(
          'Stock Received',
          balance.isNotEmpty ? 'Stock received successfully. New balance: $balance' : 'Stock received successfully.',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.green.shade800,
          colorText: Colors.white,
          duration: const Duration(seconds: 4),
        );
      }
    } catch (e) {
      final apiEx = ApiException.fromDioException(e);
      if (mounted) {
        setState(() {
          _errorMessage = apiEx.message;
          _isSubmitting = false;
        });
      }
    }
  }

  void _showProductPicker() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => _ProductPickerSheet(
        productRepository: _productRepository,
        onSelected: (prod) {
          setState(() {
            _selectedProduct = prod;
          });
          Get.back();
        },
      ),
    );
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
                    'Receive Stock',
                    style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Get.back(),
                  ),
                ],
              ),
              const SizedBox(height: 12),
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
              Text(
                'Warehouse *',
                style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                decoration: BoxDecoration(
                  border: Border.all(color: theme.colorScheme.outlineVariant),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<Warehouse>(
                    value: _selectedWarehouse,
                    isExpanded: true,
                    hint: const Text('Select Warehouse'),
                    items: widget.warehouses.map((w) {
                      return DropdownMenuItem<Warehouse>(
                        value: w,
                        child: Text(w.name),
                      );
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => _selectedWarehouse = val);
                    },
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Product *',
                style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              InkWell(
                onTap: _showProductPicker,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    border: Border.all(color: theme.colorScheme.outlineVariant),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.category_outlined, color: theme.colorScheme.primary),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _selectedProduct != null
                              ? '${_selectedProduct!.name} (${_selectedProduct!.sku})'
                              : 'Select Product',
                          style: _selectedProduct != null
                              ? theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)
                              : theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.outline),
                        ),
                      ),
                      const Icon(Icons.arrow_drop_down_rounded),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _quantityController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Quantity *',
                  hintText: 'e.g. 1.125',
                  prefixIcon: Icon(Icons.inventory_2_outlined),
                  border: OutlineInputBorder(),
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'Please enter quantity';
                  }
                  final trimmed = val.trim();
                  if (!_quantityRegex.hasMatch(trimmed)) {
                    return 'Enter a valid quantity (up to 3 decimal places)';
                  }
                  try {
                    final dec = Decimal.parse(trimmed);
                    if (dec <= Decimal.zero) {
                      return 'Quantity must be greater than 0';
                    }
                  } catch (_) {
                    return 'Invalid decimal quantity';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _noteController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Note (Optional)',
                  hintText: 'Shipment receipt note, supplier reference...',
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
                    : const Icon(Icons.check_rounded),
                label: Text(
                  _isSubmitting ? 'Receiving Stock...' : 'Receive Stock',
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

class _ProductPickerSheet extends StatefulWidget {
  const _ProductPickerSheet({
    required this.productRepository,
    required this.onSelected,
  });

  final ProductRepository productRepository;
  final ValueChanged<Product> onSelected;

  @override
  State<_ProductPickerSheet> createState() => _ProductPickerSheetState();
}

class _ProductPickerSheetState extends State<_ProductPickerSheet> {
  List<Product> _products = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _search('');
  }

  void _search(String query) async {
    setState(() => _isLoading = true);
    try {
      final res = await widget.productRepository.getProducts(search: query, limit: 30);
      if (mounted) {
        setState(() {
          _products = res.items;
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
              'Select Product',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            SearchField(
              hintText: 'Search products by name or SKU...',
              onChanged: _search,
            ),
            const SizedBox(height: 12),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _products.isEmpty
                      ? const EmptyState(
                          title: 'No Products Found',
                          message: 'Try adjusting your search query.',
                        )
                      : ListView.separated(
                          itemCount: _products.length,
                          separatorBuilder: (context, index) => const Divider(height: 1),
                          itemBuilder: (context, index) {
                            final prod = _products[index];
                            return ListTile(
                              title: Text(prod.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                              subtitle: Text('SKU: ${prod.sku} • Price: ৳ ${prod.unitPrice} / ${prod.unit}'),
                              onTap: () => widget.onSelected(prod),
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
