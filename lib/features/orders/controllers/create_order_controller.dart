// ignore_for_file: deprecated_member_use
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/utils/validators.dart';
import '../../availability/models/stock_availability.dart';
import '../../customers/models/customer.dart';
import '../../customers/repositories/customer_repository.dart';
import '../../stock/models/warehouse.dart';
import '../../stock/repositories/stock_repository.dart';
import '../models/sales_order.dart';
import '../repositories/order_repository.dart';

class DraftOrderItem {
  DraftOrderItem({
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
        shortWarningMessage = 'Only ${availability.availableQuantity} ${availability.unit} available in this warehouse; the order may fail to confirm';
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

class CreateOrderController extends GetxController {
  CreateOrderController({
    OrderRepository? orderRepository,
    CustomerRepository? customerRepository,
    StockRepository? stockRepository,
    this.initialCustomer,
    this.initialWarehouse,
    this.initialAvailability,
  })  : _orderRepository = orderRepository ?? OrderRepository(),
        _customerRepository = customerRepository ?? CustomerRepository(),
        _stockRepository = stockRepository ?? StockRepository();

  final OrderRepository _orderRepository;
  final CustomerRepository _customerRepository;
  final StockRepository _stockRepository;
  final Customer? initialCustomer;
  final Warehouse? initialWarehouse;
  final StockAvailability? initialAvailability;

  final selectedCustomer = Rxn<Customer>();
  final selectedWarehouse = Rxn<Warehouse>();
  final items = <DraftOrderItem>[].obs;
  final noteController = TextEditingController();

  final warehouses = <Warehouse>[].obs;
  final isWarehousesLoading = false.obs;

  final isSubmitting = false.obs;
  final errorMessage = RxnString();

  @override
  void onInit() {
    super.onInit();
    if (initialCustomer != null) {
      selectedCustomer.value = initialCustomer;
    }
    if (initialWarehouse != null) {
      selectedWarehouse.value = initialWarehouse;
    }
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
      final preselectedWarehouse = initialWarehouse;
      Warehouse? resolvedPreselected;
      if (preselectedWarehouse != null) {
        final match = list.where((w) => w.id == preselectedWarehouse.id).toList();
        resolvedPreselected = match.isNotEmpty ? match.first : null;
        if (resolvedPreselected == null) {
          selectedWarehouse.value = null;
          errorMessage.value =
              'The preselected warehouse is not available. Please select a warehouse.';
        } else {
          selectedWarehouse.value = resolvedPreselected;
        }
      } else if (selectedWarehouse.value == null && list.isNotEmpty) {
        selectedWarehouse.value = list.first;
      }

      final seedAvailability = initialAvailability;
      if (seedAvailability != null && items.isEmpty) {
        if (preselectedWarehouse != null && resolvedPreselected == null) {
          return;
        }
        final seedWarehouseId = selectedWarehouse.value?.id;
        if (seedWarehouseId == null) return;
        if (seedWarehouseId == seedAvailability.warehouseId) {
          addItem(seedAvailability, '1.000');
        } else {
          final availList = await _orderRepository.getAvailability(
            warehouseId: seedWarehouseId,
            productId: seedAvailability.productId,
          );
          if (availList.isNotEmpty) {
            addItem(availList.first, '1.000');
          } else {
            addItem(
              StockAvailability(
                warehouseId: seedWarehouseId,
                warehouseName: selectedWarehouse.value?.name ?? '',
                productId: seedAvailability.productId,
                sku: seedAvailability.sku,
                productName: seedAvailability.productName,
                unit: seedAvailability.unit,
                unitPrice: seedAvailability.unitPrice,
                availableQuantity: '0.000',
                availabilityStatus: 'out_of_stock',
              ),
              '1.000',
            );
          }
        }
      }
    } catch (_) {
      // Ignore
    } finally {
      isWarehousesLoading.value = false;
    }
  }

  Future<List<Customer>> searchCustomers(String query) async {
    try {
      final res = await _customerRepository.getCustomers(search: query, limit: 30);
      return res.items;
    } catch (_) {
      return [];
    }
  }

  Future<List<StockAvailability>> searchAvailability(String query) async {
    final whId = selectedWarehouse.value?.id;
    if (whId == null) return [];
    try {
      return await _orderRepository.getAvailability(
        warehouseId: whId,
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
      errorMessage.value = 'Product "${stockAvail.productName}" is already added to order.';
      return false;
    }

    errorMessage.value = null;
    items.add(DraftOrderItem(availability: stockAvail, quantity: qty));
    items.refresh();
    return true;
  }

  void removeItem(int index) {
    if (index >= 0 && index < items.length) {
      items.removeAt(index);
    }
  }

  void onWarehouseChanged(Warehouse? warehouse) async {
    if (selectedWarehouse.value?.id != warehouse?.id) {
      selectedWarehouse.value = warehouse;
      await recheckAvailabilityForAllItems();
    }
  }

  Future<void> recheckAvailabilityForAllItems() async {
    final whId = selectedWarehouse.value?.id;
    if (whId == null) return;

    for (final item in items) {
      try {
        final list = await _orderRepository.getAvailability(
          warehouseId: whId,
          productId: item.productId,
        );
        if (list.isNotEmpty) {
          item.availability = list.first;
          item.updateQuantity(item.quantity);
        } else {
          item.availability = StockAvailability(
            warehouseId: whId,
            warehouseName: selectedWarehouse.value?.name ?? '',
            productId: item.productId,
            sku: item.availability.sku,
            productName: item.availability.productName,
            unit: item.availability.unit,
            unitPrice: item.availability.unitPrice,
            availableQuantity: '0.000',
            availabilityStatus: 'out_of_stock',
          );
          item.updateQuantity(item.quantity);
        }
      } catch (_) {
        // Ignore network error during recheck
      }
    }
    items.refresh();
  }

  Future<SalesOrder?> submitOrder() async {
    if (selectedCustomer.value == null) {
      errorMessage.value = 'Please select a customer.';
      return null;
    }
    if (selectedWarehouse.value == null) {
      errorMessage.value = 'Please select a warehouse.';
      return null;
    }
    if (items.isEmpty) {
      errorMessage.value = 'Please add at least one line item.';
      return null;
    }

    isSubmitting.value = true;
    errorMessage.value = null;

    try {
      final payloadItems = items.map((i) {
        return {
          'product_id': i.productId,
          'quantity': i.quantity,
        };
      }).toList();

      final created = await _orderRepository.createOrder(
        customerId: selectedCustomer.value!.id,
        warehouseId: selectedWarehouse.value!.id,
        items: payloadItems,
        note: noteController.text.trim(),
      );
      return created;
    } catch (e) {
      final apiEx = ApiException.fromDioException(e);
      errorMessage.value = apiEx.message;
      return null;
    } finally {
      isSubmitting.value = false;
    }
  }
}
