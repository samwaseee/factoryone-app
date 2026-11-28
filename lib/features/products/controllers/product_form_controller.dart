// ignore_for_file: deprecated_member_use
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/api/api_exception.dart';
import '../models/product.dart';
import '../repositories/product_repository.dart';

class ProductFormController extends GetxController {
  ProductFormController({ProductRepository? repository})
      : _repository = repository ?? ProductRepository();

  final ProductRepository _repository;

  final formKey = GlobalKey<FormState>();
  final skuController = TextEditingController();
  final nameController = TextEditingController();
  final unitController = TextEditingController(text: 'tonne');
  final unitPriceController = TextEditingController();
  final reorderLevelController = TextEditingController(text: '0.000');

  final isActive = true.obs;
  final isSubmitting = false.obs;
  final errorMessage = RxnString();

  Product? editingProduct;

  final priceRegex = RegExp(r'^\d+(\.\d{1,2})?$');
  final quantityRegex = RegExp(r'^\d+(\.\d{1,3})?$');

  void initForm(Product? product) {
    editingProduct = product;
    if (product != null) {
      skuController.text = product.sku;
      nameController.text = product.name;
      unitController.text = product.unit;
      unitPriceController.text = product.unitPrice;
      reorderLevelController.text = product.reorderLevel;
      isActive.value = product.isActive;
    } else {
      skuController.clear();
      nameController.clear();
      unitController.text = 'tonne';
      unitPriceController.clear();
      reorderLevelController.text = '0.000';
      isActive.value = true;
    }
  }

  @override
  void onClose() {
    skuController.dispose();
    nameController.dispose();
    unitController.dispose();
    unitPriceController.dispose();
    reorderLevelController.dispose();
    super.onClose();
  }

  bool validatePrice(String? value) {
    if (value == null || value.trim().isEmpty) return false;
    final trimmed = value.trim();
    if (!priceRegex.hasMatch(trimmed)) return false;
    try {
      final dec = Decimal.parse(trimmed);
      return dec > Decimal.zero;
    } catch (_) {
      return false;
    }
  }

  bool validateQuantity(String? value) {
    if (value == null || value.trim().isEmpty) return false;
    final trimmed = value.trim();
    if (!quantityRegex.hasMatch(trimmed)) return false;
    try {
      final dec = Decimal.parse(trimmed);
      return dec >= Decimal.zero;
    } catch (_) {
      return false;
    }
  }

  Future<Product?> submit() async {
    if (!formKey.currentState!.validate()) return null;

    isSubmitting.value = true;
    errorMessage.value = null;

    try {
      Product result;
      if (editingProduct != null) {
        final payload = <String, dynamic>{
          'sku': skuController.text.trim(),
          'name': nameController.text.trim(),
          'unit': unitController.text.trim(),
          'unit_price': unitPriceController.text.trim(),
          'reorder_level': reorderLevelController.text.trim(),
          'is_active': isActive.value,
        };
        result = await _repository.updateProduct(editingProduct!.id, payload);
      } else {
        result = await _repository.createProduct(
          sku: skuController.text.trim(),
          name: nameController.text.trim(),
          unitPrice: unitPriceController.text.trim(),
          unit: unitController.text.trim(),
          reorderLevel: reorderLevelController.text.trim(),
        );
      }
      return result;
    } catch (e) {
      final apiEx = ApiException.fromDioException(e);
      errorMessage.value = apiEx.message;
      return null;
    } finally {
      isSubmitting.value = false;
    }
  }
}
