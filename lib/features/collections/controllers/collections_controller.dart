import 'package:get/get.dart';

import '../../../core/api/api_exception.dart';
import '../../orders/models/payment.dart';
import '../repositories/collection_repository.dart';

class CollectionsController extends GetxController {
  CollectionsController({CollectionRepository? repository})
      : _repository = repository ?? CollectionRepository();

  final CollectionRepository _repository;

  final payments = <Payment>[].obs;
  final isLoading = false.obs;
  final isMoreLoading = false.obs;
  final errorMessage = RxnString();

  final filterCustomerId = RxnInt();
  final filterCustomerName = RxnString();
  final filterOrderId = RxnInt();
  final filterFrom = RxnString();
  final filterTo = RxnString();

  int _page = 1;
  final int _limit = 20;
  final hasMore = false.obs;

  int _fetchGeneration = 0;

  bool get hasActiveFilters =>
      filterCustomerId.value != null ||
      filterOrderId.value != null ||
      (filterFrom.value != null && filterFrom.value!.trim().isNotEmpty) ||
      (filterTo.value != null && filterTo.value!.trim().isNotEmpty);

  @override
  void onInit() {
    super.onInit();
    // Check if arguments passed initial filters (e.g. from dashboard Today filter)
    final args = Get.arguments;
    if (args is Map) {
      if (args['customer_id'] != null) {
        filterCustomerId.value = int.tryParse(args['customer_id'].toString());
      }
      if (args['customer_name'] != null) {
        filterCustomerName.value = args['customer_name'].toString();
      }
      if (args['from'] != null) {
        filterFrom.value = args['from'].toString();
      }
      if (args['to'] != null) {
        filterTo.value = args['to'].toString();
      }
    }
    fetchPayments(refresh: true);
  }

  void setFilters({
    int? customerId,
    String? customerName,
    int? orderId,
    String? from,
    String? to,
  }) {
    filterCustomerId.value = customerId;
    if (customerName != null) {
      filterCustomerName.value = customerName;
    } else if (customerId == null) {
      filterCustomerName.value = null;
    }
    filterOrderId.value = orderId;
    filterFrom.value = from;
    filterTo.value = to;
    fetchPayments(refresh: true);
  }

  void clearFilters() {
    filterCustomerId.value = null;
    filterCustomerName.value = null;
    filterOrderId.value = null;
    filterFrom.value = null;
    filterTo.value = null;
    fetchPayments(refresh: true);
  }

  Future<void> fetchPayments({bool refresh = false}) async {
    final currentGeneration = ++_fetchGeneration;
    final targetPage = refresh ? 1 : _page + 1;

    if (targetPage == 1) {
      isLoading.value = true;
    } else {
      isMoreLoading.value = true;
    }
    errorMessage.value = null;

    try {
      final res = await _repository.getPayments(
        customerId: filterCustomerId.value,
        orderId: filterOrderId.value,
        from: filterFrom.value,
        to: filterTo.value,
        page: targetPage,
        limit: _limit,
      );

      if (currentGeneration != _fetchGeneration) return; // Ignore stale response

      if (targetPage == 1) {
        payments.value = res.items;
      } else {
        payments.addAll(res.items);
      }

      _page = targetPage;
      hasMore.value = payments.length < res.total;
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
      fetchPayments(refresh: false);
    }
  }

  Future<void> refreshList() => fetchPayments(refresh: true);
}
