import 'package:get/get.dart';

import '../../../core/api/api_exception.dart';
import '../models/sales_order.dart';
import '../repositories/order_repository.dart';

class OrderListController extends GetxController {
  OrderListController({OrderRepository? repository})
      : _repository = repository ?? OrderRepository();

  final OrderRepository _repository;

  final orders = <SalesOrder>[].obs;
  final isLoading = false.obs;
  final isMoreLoading = false.obs;
  final errorMessage = RxnString();
  final selectedStatus = 'all'.obs; // all, draft, confirmed, cancelled
  final isUnpaid = false.obs;
  final searchQuery = ''.obs;

  int _page = 1;
  final int _limit = 20;
  final hasMore = false.obs;

  int _fetchGeneration = 0;

  @override
  void onInit() {
    super.onInit();
    fetchOrders(refresh: true);
  }

  void filterByStatus(String status) {
    if (selectedStatus.value != status) {
      selectedStatus.value = status;
      fetchOrders(refresh: true);
    }
  }

  void toggleUnpaid(bool value) {
    if (isUnpaid.value != value) {
      isUnpaid.value = value;
      fetchOrders(refresh: true);
    }
  }

  void setSearchQuery(String query) {
    if (searchQuery.value != query) {
      searchQuery.value = query;
      fetchOrders(refresh: true);
    }
  }

  Future<void> fetchOrders({bool refresh = false}) async {
    final currentGeneration = ++_fetchGeneration;
    final targetPage = refresh ? 1 : _page + 1;

    if (targetPage == 1) {
      isLoading.value = true;
    } else {
      isMoreLoading.value = true;
    }
    errorMessage.value = null;

    try {
      final apiStatus = selectedStatus.value == 'all' ? null : selectedStatus.value;
      final res = await _repository.getOrders(
        status: apiStatus,
        search: searchQuery.value.trim().isNotEmpty ? searchQuery.value : null,
        unpaid: isUnpaid.value ? true : null,
        page: targetPage,
        limit: _limit,
      );

      if (currentGeneration != _fetchGeneration) return; // Ignore stale response

      if (targetPage == 1) {
        orders.value = res.items;
      } else {
        orders.addAll(res.items);
      }

      _page = targetPage;
      hasMore.value = orders.length < res.total;
    } catch (e) {
      if (currentGeneration != _fetchGeneration) return;
      final apiEx = ApiException.fromDioException(e);
      errorMessage.value = apiEx.message;
    } finally {
      if (currentGeneration == _fetchGeneration) {
        isLoading.value = false;
        isMoreLoading.value = false;
      }
    }
  }

  void loadNextPage() {
    if (!isLoading.value && !isMoreLoading.value && hasMore.value) {
      fetchOrders(refresh: false);
    }
  }

  Future<void> refreshList() => fetchOrders(refresh: true);
}
