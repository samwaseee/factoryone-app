// ignore_for_file: deprecated_member_use
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/utils/validators.dart';
import '../../availability/models/stock_availability.dart';
import '../../orders/repositories/order_repository.dart';
import '../../stock/models/warehouse.dart';
import '../../stock/repositories/stock_repository.dart';
import '../models/stock_transfer.dart';
import '../repositories/transfer_repository.dart';

class DraftTransferItem {
  DraftTransferItem({
    required this.availability,
    required this.quantity,
  }) {
    _checkShortage();
  }

  StockAvailability availability;
  String quantity; // decimal string
  bool isShort = false;
  String? shortWarningMessage;

  int get productId => availability.productId;

  void _checkShortage() {
    try {
      final req = Decimal.parse(quantity.trim());
      final avail = Decimal.parse(availability.availableQuantity.trim());
      if (req > avail) {
        isShort = true;
        shortWarningMessage = 'Only ${availability.availableQuantity} available';
      } else {
        isShort = false;
        shortWarningMessage = null;
      }
    } catch (_) {
      isShort = false;
      shortWarningMessage = null;
    }
  }

  void updateQuantity(String newQty) {
    quantity = newQty;
    _checkShortage();
  }
}

class CreateTransferController extends GetxController {
  CreateTransferController({
    TransferRepository? transferRepository,
    StockRepository? stockRepository,
    OrderRepository? orderRepository,
  })  : _transferRepository = transferRepository ?? TransferRepository(),
        _stockRepository = stockRepository ?? StockRepository(),
        _orderRepository = orderRepository ?? OrderRepository();

  final TransferRepository _transferRepository;
  final StockRepository _stockRepository;
  final OrderRepository _orderRepository;

  final sourceWarehouse = Rxn<Warehouse>();
  final destinationWarehouse = Rxn<Warehouse>();
  final items = <DraftTransferItem>[].obs;
  final noteController = TextEditingController();

  final warehouses = <Warehouse>[].obs;
  final isWarehousesLoading = false.obs;

  final isSubmitting = false.obs;
  final errorMessage = RxnString();
  final lastShortages = Rxn<List<Map<String, dynamic>>>();

  @override
  void onInit() {
    super.onInit();
    loadWarehouses();
  }

  @override
  void onClose() {
    noteController.dispose();
    super.onClose();
  }

  Future<void> loadWarehouses() async {
    isWarehousesLoading.value = true;
    try {
      final list = await _stockRepository.getWarehouses();
      warehouses.value = list;
      if (list.length >= 2) {
        sourceWarehouse.value = list[0];
        destinationWarehouse.value = list[1];
      } else if (list.isNotEmpty) {
        sourceWarehouse.value = list[0];
      }
    } catch (_) {
      // Ignore
    } finally {
      isWarehousesLoading.value = false;
    }
  }

  Future<List<StockAvailability>> searchAvailability(String query) async {
    final srcId = sourceWarehouse.value?.id;
    if (srcId == null) return [];
    try {
      return await _orderRepository.getAvailability(
        warehouseId: srcId,
        search: query,
      );
    } catch (_) {
      return [];
    }
  }

  bool addItem(StockAvailability stockAvail, String quantity) {
    if (!Validators.isPositiveQuantity(quantity)) {
      errorMessage.value = 'Invalid quantity format. Enter up to 3 decimal places (> 0).';
      return false;
    }
    final qty = quantity.trim();

    final exists = items.any((i) => i.productId == stockAvail.productId);
    if (exists) {
      errorMessage.value = 'Product "${stockAvail.productName}" is already added to transfer.';
      return false;
    }

    errorMessage.value = null;
    items.add(DraftTransferItem(availability: stockAvail, quantity: qty));
    items.refresh();
    return true;
  }

  void removeItem(int index) {
    if (index >= 0 && index < items.length) {
      items.removeAt(index);
    }
  }

  void onSourceWarehouseChanged(Warehouse? warehouse) async {
    if (sourceWarehouse.value?.id != warehouse?.id) {
      sourceWarehouse.value = warehouse;
      items.clear(); // Clear items when source warehouse changes
    }
  }

  Future<StockTransfer?> submitTransfer() async {
    if (sourceWarehouse.value == null) {
      errorMessage.value = 'Please select a source warehouse.';
      return null;
    }
    if (destinationWarehouse.value == null) {
      errorMessage.value = 'Please select a destination warehouse.';
      return null;
    }
    if (sourceWarehouse.value!.id == destinationWarehouse.value!.id) {
      errorMessage.value = 'Source and destination warehouses must differ.';
      return null;
    }
    if (items.isEmpty) {
      errorMessage.value = 'Please add at least one line item.';
      return null;
    }
    if (items.any((i) => i.isShort)) {
      errorMessage.value = 'Cannot submit transfer while items exceed available stock.';
      return null;
    }

    isSubmitting.value = true;
    errorMessage.value = null;
    lastShortages.value = null;

    try {
      final payloadItems = items.map((i) {
        return {
          'product_id': i.productId,
          'quantity': i.quantity,
        };
      }).toList();

      final created = await _transferRepository.createStockTransfer(
        sourceWarehouseId: sourceWarehouse.value!.id,
        destinationWarehouseId: destinationWarehouse.value!.id,
        items: payloadItems,
        note: noteController.text.trim(),
      );
      return created;
    } catch (e) {
      final apiEx = ApiException.fromDioException(e);
      errorMessage.value = apiEx.message;

      final data = apiEx.data;
      if (data is Map<String, dynamic> && data.containsKey('shortages')) {
        final rawShortages = data['shortages'] as List? ?? [];
        lastShortages.value = rawShortages.whereType<Map<String, dynamic>>().toList();
      }
      return null;
    } finally {
      isSubmitting.value = false;
    }
  }
}
