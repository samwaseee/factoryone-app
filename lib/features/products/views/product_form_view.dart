// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/product_form_controller.dart';
import '../models/product.dart';

class ProductFormView extends StatefulWidget {
  const ProductFormView({
    super.key,
    this.product,
  });

  final Product? product;

  @override
  State<ProductFormView> createState() => _ProductFormViewState();
}

class _ProductFormViewState extends State<ProductFormView> {
  late final ProductFormController controller;

  @override
  void initState() {
    super.initState();
    controller = Get.put(ProductFormController());
    controller.initForm(widget.product);
  }

  void _onSubmit() async {
    final result = await controller.submit();
    if (result != null) {
      Get.back<Product>(result: result);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isEditing = widget.product != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Edit Product' : 'Add New Product'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: controller.formKey,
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
              TextFormField(
                controller: controller.skuController,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'SKU *',
                  hintText: 'e.g. TMT-12',
                  prefixIcon: Icon(Icons.qr_code_rounded),
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'SKU is required';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: controller.nameController,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Product Name *',
                  hintText: 'e.g. TMT Bar 12mm',
                  prefixIcon: Icon(Icons.category_outlined),
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Product name is required';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: controller.unitController,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Unit *',
                  hintText: 'e.g. tonne',
                  prefixIcon: Icon(Icons.scale_outlined),
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Unit is required';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: controller.unitPriceController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Unit Price (BDT) *',
                  hintText: '95000.00',
                  prefixIcon: Icon(Icons.attach_money_rounded),
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (!controller.validatePrice(value)) {
                    return 'Enter a valid price (max 2 decimal places, > 0)';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: controller.reorderLevelController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                textInputAction: TextInputAction.done,
                decoration: const InputDecoration(
                  labelText: 'Reorder Level *',
                  hintText: '20.000',
                  prefixIcon: Icon(Icons.notifications_active_outlined),
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (!controller.validateQuantity(value)) {
                    return 'Enter a valid reorder level (max 3 decimal places, >= 0)';
                  }
                  return null;
                },
              ),
              if (isEditing) ...[
                const SizedBox(height: 16),
                Obx(() {
                  return SwitchListTile(
                    title: const Text('Active Product'),
                    subtitle: const Text('Available for stock and sales orders'),
                    value: controller.isActive.value,
                    onChanged: (val) => controller.isActive.value = val,
                  );
                }),
              ],
              const SizedBox(height: 32),
              Obx(() {
                final submitting = controller.isSubmitting.value;
                return FilledButton.icon(
                  onPressed: submitting ? null : _onSubmit,
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  icon: submitting
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : Icon(isEditing ? Icons.save_outlined : Icons.add_outlined),
                  label: Text(
                    submitting ? 'Saving...' : (isEditing ? 'Save Changes' : 'Create Product'),
                    style: const TextStyle(fontSize: 16),
                  ),
                );
              }),
            ],
          ),
        ),
      ),
    );
  }
}
