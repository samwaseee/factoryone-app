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
  final isCheckingAvailability = false.obs;
  final errorMessage = RxnString();
  final lineAvailability = <int, StockAvailability>{}.obs;

  int? currentOrderId;

  Future<void> fetchOrderDetails(int id) async {
    currentOrderId = id;
    isLoading.value = true;
    errorMessage.value = null;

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

  Future<ApiException?> confirmOrder({Map<String, dynamic>? body}) async {
    if (currentOrderId == null) return null;
    isActionLoading.value = true;
    try {
      final updated = await _repository.confirmOrder(currentOrderId!, body: body);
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

  Future<void> checkLineAvailability() async {
    final ord = order.value;
    if (ord == null || ord.items == null) return;

    isCheckingAvailability.value = true;
    try {
      final list = await _repository.getAvailability(warehouseId: ord.warehouseId);
      final map = <int, StockAvailability>{};
      for (final item in ord.items!) {
        final match = list.firstWhereOrNull((a) => a.productId == item.productId);
        if (match != null) {
          map[item.productId] = match;
        }
      }
      lineAvailability.value = map;
    } catch (_) {
      // Ignore
    } finally {
      isCheckingAvailability.value = false;
    }
  }

  bool isItemShort(int productId, String requestedQty) {
    final avail = lineAvailability[productId];
    if (avail == null) return false;
    try {
      final req = Decimal.parse(requestedQty);
      final av = Decimal.parse(avail.availableQuantity);
      return req > av;
    } catch (_) {
      return false;
    }
  }

  Future<void> refreshDetails() async {
    if (currentOrderId != null) {
      await fetchOrderDetails(currentOrderId!);
      await checkLineAvailability();
    }
  }
}
