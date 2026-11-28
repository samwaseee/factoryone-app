import 'package:decimal/decimal.dart';
import 'package:get/get.dart';

import '../../../core/api/api_exception.dart';
import '../../availability/models/stock_availability.dart';
import '../models/sales_order.dart';
import '../repositories/order_repository.dart';

class OrderDetailController extends GetxController {
  OrderDetailController({OrderRepository? repository})
      : _repository = repository ?? OrderRepository();

  final OrderRepository _repository;

  final order = Rxn<SalesOrder>();
  final isLoading = false.obs;
  final isActionLoading = false.obs;
  final errorMessage = RxnString();

  final lineAvailability = <int, StockAvailability>{}.obs;
  final isCheckingAvailability = false.obs;

  int? currentOrderId;

  Future<void> fetchOrderDetails(int id) async {
    currentOrderId = id;
    isLoading.value = true;
    errorMessage.value = null;
    lineAvailability.clear();

    try {
      final data = await _repository.getOrderDetails(id);
      order.value = data;
    } catch (e) {
      final apiEx = ApiException.fromDioException(e);
      errorMessage.value = apiEx.message;
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> checkLineAvailability() async {
    final ord = order.value;
    if (ord == null || ord.items == null) return;
    isCheckingAvailability.value = true;
    try {
      final map = <int, StockAvailability>{};
      for (final item in ord.items!) {
        final list = await _repository.getAvailability(
          warehouseId: ord.warehouseId,
          productId: item.productId,
        );
        if (list.isNotEmpty) {
          map[item.productId] = list.first;
        }
      }
      lineAvailability.value = map;
    } catch (_) {
      // Ignore
    } finally {
      isCheckingAvailability.value = false;
    }
  }

  bool isItemShort(int productId, String orderedQty) {
    final avail = lineAvailability[productId];
    if (avail == null) return false;
    try {
      final req = Decimal.parse(orderedQty.trim());
      final available = Decimal.parse(avail.availableQuantity.trim());
      return req > available;
    } catch (_) {
      return false;
    }
  }

  Future<ApiException?> confirmOrder() async {
    if (currentOrderId == null) return null;
    isActionLoading.value = true;
    try {
      final updated = await _repository.confirmOrder(currentOrderId!);
      order.value = updated;
      await fetchOrderDetails(currentOrderId!);
      return null;
    } catch (e) {
      return ApiException.fromDioException(e);
    } finally {
      isActionLoading.value = false;
    }
  }

  Future<ApiException?> cancelOrder() async {
    if (currentOrderId == null) return null;
    isActionLoading.value = true;
    try {
      final updated = await _repository.cancelOrder(currentOrderId!);
      order.value = updated;
      await fetchOrderDetails(currentOrderId!);
      return null;
    } catch (e) {
      return ApiException.fromDioException(e);
    } finally {
      isActionLoading.value = false;
    }
  }

  Future<ApiException?> recordPayment({
    required String amount,
    required String method,
    String? reference,
  }) async {
    if (currentOrderId == null) return null;
    isActionLoading.value = true;
    try {
      await _repository.recordPayment(
        currentOrderId!,
        amount: amount,
        method: method,
        reference: reference,
      );
      await fetchOrderDetails(currentOrderId!);
      return null;
    } catch (e) {
      return ApiException.fromDioException(e);
    } finally {
      isActionLoading.value = false;
    }
  }

  Future<void> refreshDetails() async {
    if (currentOrderId != null) {
      await fetchOrderDetails(currentOrderId!);
    }
  }
}
