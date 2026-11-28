// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../models/customer.dart';
import '../repositories/customer_repository.dart';

class CustomerFormController extends GetxController {
  CustomerFormController({CustomerRepository? repository})
      : _repository = repository ?? CustomerRepository();

  final CustomerRepository _repository;

  final formKey = GlobalKey<FormState>();
  final nameController = TextEditingController();
  final phoneController = TextEditingController();
  final addressController = TextEditingController();
  final creditLimitController = TextEditingController(text: '0.00');

  final isSubmitting = false.obs;
  final errorMessage = RxnString();
  final isActive = true.obs;

  Customer? editingCustomer;

  void initForm(Customer? customer) {
    editingCustomer = customer;
    if (customer != null) {
      nameController.text = customer.name;
      phoneController.text = customer.phone ?? '';
      addressController.text = customer.address ?? '';
      creditLimitController.text = customer.creditLimit;
      isActive.value = customer.isActive;
    } else {
      nameController.clear();
      phoneController.clear();
      addressController.clear();
      creditLimitController.text = '0.00';
      isActive.value = true;
    }
  }

  @override
  void onClose() {
    nameController.dispose();
    phoneController.dispose();
    addressController.dispose();
    creditLimitController.dispose();
    super.onClose();
  }

  Future<Customer?> submit() async {
    if (!formKey.currentState!.validate()) return null;

    isSubmitting.value = true;
    errorMessage.value = null;

    try {
      Customer result;
      if (editingCustomer != null) {
        final payload = <String, dynamic>{
          'name': nameController.text.trim(),
          'phone': phoneController.text.trim(),
          'address': addressController.text.trim(),
          'credit_limit': creditLimitController.text.trim(),
          'is_active': isActive.value,
        };
        result = await _repository.updateCustomer(editingCustomer!.id, payload);
      } else {
        result = await _repository.createCustomer(
          name: nameController.text.trim(),
          phone: phoneController.text.trim(),
          address: addressController.text.trim(),
          creditLimit: creditLimitController.text.trim(),
        );
      }
      return result;
    } catch (e) {
      errorMessage.value = e.toString().replaceAll('Exception: ', '');
      return null;
    } finally {
      isSubmitting.value = false;
    }
  }
}
