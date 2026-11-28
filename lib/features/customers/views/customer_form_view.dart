// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/utils/validators.dart';
import '../controllers/customer_form_controller.dart';
import '../models/customer.dart';

class CustomerFormView extends StatefulWidget {
  const CustomerFormView({
    super.key,
    this.customer,
  });

  final Customer? customer;

  @override
  State<CustomerFormView> createState() => _CustomerFormViewState();
}

class _CustomerFormViewState extends State<CustomerFormView> {
  late final CustomerFormController controller;

  @override
  void initState() {
    super.initState();
    controller = Get.put(CustomerFormController());
    controller.initForm(widget.customer);
  }

  void _onSubmit() async {
    final result = await controller.submit();
    if (result != null) {
      Get.back<Customer>(result: result);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isEditing = widget.customer != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Edit Customer' : 'Add New Customer'),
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
                controller: controller.nameController,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Customer Name *',
                  hintText: 'e.g. Acme Industries Ltd',
                  prefixIcon: Icon(Icons.business_outlined),
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Customer name is required';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: controller.phoneController,
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Phone Number',
                  hintText: '+8801700000000',
                  prefixIcon: Icon(Icons.phone_outlined),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: controller.addressController,
                maxLines: 2,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Address',
                  hintText: 'Street address, City',
                  prefixIcon: Icon(Icons.location_on_outlined),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: controller.creditLimitController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                textInputAction: TextInputAction.done,
                decoration: const InputDecoration(
                  labelText: 'Credit Limit (BDT)',
                  hintText: '1000000.00',
                  prefixIcon: Icon(Icons.credit_card_outlined),
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value != null && value.trim().isNotEmpty) {
                    if (!Validators.isNonNegativeMoney(value)) {
                      return 'Enter a valid non-negative credit limit (max 2 decimal places, >= 0)';
                    }
                  }
                  return null;
                },
              ),
              if (isEditing) ...[
                const SizedBox(height: 16),
                Obx(() {
                  return SwitchListTile(
                    title: const Text('Active Account'),
                    subtitle: const Text('Allow this customer to place orders'),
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
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Icon(isEditing ? Icons.save_outlined : Icons.add_outlined),
                  label: Text(
                    submitting
                        ? 'Saving...'
                        : (isEditing ? 'Save Changes' : 'Create Customer'),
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
