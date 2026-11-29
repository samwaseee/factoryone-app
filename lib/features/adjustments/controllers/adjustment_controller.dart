// ignore_for_file: deprecated_member_use
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/utils/validators.dart';
import '../../availability/models/stock_availability.dart';
import '../../availability/repositories/availability_repository.dart';
import '../../stock/models/warehouse.dart';
import '../../stock/repositories/stock_repository.dart';
import '../models/stock_adjustment.dart';
import '../repositories/adjustment_repository.dart';

class AdjustmentController extends GetxController {
  AdjustmentController({
    AdjustmentRepository? adjustmentRepository,
    AvailabilityRepository? availabilityRepository,
    StockRepository? stockRepository,
  })  : _adjustmentRepository = adjustmentRepository ?? AdjustmentRepository(),
        _availabilityRepository = availabilityRepository ?? AvailabilityRepository(),
        _stockRepository = stockRepository ?? StockRepository();

  final AdjustmentRepository _adjustmentRepository;
  final AvailabilityRepository _availabilityRepository;
  final StockRepository _stockRepository;

  final warehouses = <Warehouse>[].obs;
  final isWarehousesLoading = false.obs;
  final selectedWarehouse = Rxn<Warehouse>();
  final selectedProduct = Rxn<StockAvailability>();
  final direction = AdjustmentDirection.increase.obs;

  final quantityController = TextEditingController();
  final reasonController = TextEditingController();
  final quantityRx = ''.obs;
  final reasonRx = ''.obs;

  final isSubmitting = false.obs;
  final errorMessage = RxnString();
  final lastApiException = Rxn<ApiException>();

  final isProductSearchLoading = false.obs;
  final productSearchResults = <StockAvailability>[].obs;

  @override
  void onInit() {
    super.onInit();
    quantityController.addListener(() {
      quantityRx.value = quantityController.text;
    });
    reasonController.addListener(() {
      reasonRx.value = reasonController.text;
    });
  }

  @override
  void onClose() {
    quantityController.dispose();
    reasonController.dispose();
    super.onClose();
  }

  void initWarehouses(List<Warehouse> initialList, [Warehouse? initialSelected]) {
    if (initialList.isNotEmpty) {
      warehouses.value = initialList;
      if (initialSelected != null) {
        selectedWarehouse.value = initialSelected;
      } else {
        selectedWarehouse.value = initialList.first;
      }
    } else {
      loadWarehouses();
    }
  }

  Future<void> loadWarehouses() async {
    isWarehousesLoading.value = true;
    try {
      final list = await _stockRepository.getWarehouses();
      warehouses.value = list;
      if (list.isNotEmpty && selectedWarehouse.value == null) {
        selectedWarehouse.value = list.first;
      }
    } catch (_) {
      // Ignore
    } finally {
      isWarehousesLoading.value = false;
    }
  }

  void onWarehouseChanged(Warehouse? warehouse) {
    if (selectedWarehouse.value?.id != warehouse?.id) {
      selectedWarehouse.value = warehouse;
      selectedProduct.value = null;
      productSearchResults.clear();
      errorMessage.value = null;
    }
  }

  Future<List<StockAvailability>> searchProducts(String query) async {
    final whId = selectedWarehouse.value?.id;
    if (whId == null) {
      productSearchResults.clear();
      return [];
    }

    isProductSearchLoading.value = true;
    try {
      final res = await _availabilityRepository.getAvailability(
        warehouseId: whId,
        search: query,
      );
      productSearchResults.value = res.items;
      return res.items;
    } catch (_) {
      productSearchResults.clear();
      return [];
    } finally {
      isProductSearchLoading.value = false;
    }
  }

  void selectProduct(StockAvailability? product) {
    selectedProduct.value = product;
    errorMessage.value = null;
  }

  void setDirection(AdjustmentDirection newDirection) {
    direction.value = newDirection;
  }

  Decimal get currentBalance {
    final raw = selectedProduct.value?.availableQuantity.trim() ?? '';
    return Decimal.tryParse(raw) ?? Decimal.zero;
  }

  Decimal? get parsedQuantity {
    final text = quantityController.text.trim();
    if (!Validators.isPositiveQuantity(text)) return null;
    return Decimal.tryParse(text);
  }

  bool get isBelowZeroBalance {
    final qty = parsedQuantity;
    if (selectedProduct.value == null || qty == null) return false;
    return isBelowZero(
      current: currentBalance,
      quantity: qty,
      direction: direction.value,
    );
  }

  Decimal? get newBalance {
    if (selectedProduct.value == null) return null;
    final qty = parsedQuantity ?? Decimal.zero;
    return computeNewBalance(
      current: currentBalance,
      quantity: qty,
      direction: direction.value,
    );
  }

  String get previewText {
    quantityRx();
    direction();
    final prod = selectedProduct.value;
    if (prod == null) return '';
    return formatLivePreview(
      current: currentBalance,
      quantity: parsedQuantity,
      direction: direction.value,
    );
  }

  String get signedQuantityChange {
    final qty = parsedQuantity;
    if (qty == null) return '';
    return toSignedQuantityChange(qty, direction.value);
  }

  String get signedDisplayChange {
    final qty = parsedQuantity;
    if (qty == null) return '';
    return toSignedDisplayChange(qty, direction.value);
  }

  bool get canSubmit {
    quantityRx();
    reasonRx();
    direction();
    final wh = selectedWarehouse.value;
    final prod = selectedProduct.value;

    if (wh == null || prod == null) return false;
    if (isSubmitting.value) return false;

    final qty = parsedQuantity;
    if (qty == null || qty <= Decimal.zero) return false;
    if (isBelowZeroBalance) return false;
    if (reasonController.text.trim().length < 3) return false;

    return true;
  }

  Future<StockAdjustmentResult?> submitAdjustment() async {
    if (!canSubmit) {
      if (selectedWarehouse.value == null) {
        errorMessage.value = 'Please select a warehouse.';
      } else if (selectedProduct.value == null) {
        errorMessage.value = 'Please select a product.';
      } else if (parsedQuantity == null || parsedQuantity! <= Decimal.zero) {
        errorMessage.value = 'Enter a valid positive quantity (max 3 decimal places, > 0).';
      } else if (isBelowZeroBalance) {
        errorMessage.value = 'Decrease would reduce stock balance below zero.';
      } else if (reasonController.text.trim().length < 3) {
        errorMessage.value = 'Reason must be at least 3 characters.';
      }
      return null;
    }

    isSubmitting.value = true;
    errorMessage.value = null;
    lastApiException.value = null;

    try {
      final change = signedQuantityChange;
      final result = await _adjustmentRepository.createAdjustment(
        warehouseId: selectedWarehouse.value!.id,
        productId: selectedProduct.value!.productId,
        quantityChange: change,
        reason: reasonController.text.trim(),
      );
      return result;
    } catch (e) {
      final apiEx = ApiException.fromDioException(e);
      lastApiException.value = apiEx;
      errorMessage.value = apiEx.message;
      return null;
    } finally {
      isSubmitting.value = false;
    }
  }
}
