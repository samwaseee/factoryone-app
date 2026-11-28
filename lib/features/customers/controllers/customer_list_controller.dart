import 'package:get/get.dart';

import '../../../core/api/api_exception.dart';
import '../models/customer.dart';
import '../repositories/customer_repository.dart';

class CustomerListController extends GetxController {
  CustomerListController({CustomerRepository? repository})
      : _repository = repository ?? CustomerRepository();

  final CustomerRepository _repository;

  final customers = <Customer>[].obs;
  final isLoading = false.obs;
  final isMoreLoading = false.obs;
  final errorMessage = RxnString();
  final searchQuery = ''.obs;

  int _page = 1;
  final int _limit = 20;
  final hasMore = false.obs;

  @override
  void onInit() {
    super.onInit();
    fetchCustomers(refresh: true);
  }

  Future<void> fetchCustomers({bool refresh = false}) async {
    final targetPage = refresh ? 1 : _page + 1;

    if (targetPage == 1) {
      isLoading.value = true;
    } else {
      isMoreLoading.value = true;
    }
    errorMessage.value = null;

    try {
      final res = await _repository.getCustomers(
        page: targetPage,
        limit: _limit,
        search: searchQuery.value,
      );

      if (targetPage == 1) {
        customers.value = res.items;
      } else {
        customers.addAll(res.items);
      }

      _page = targetPage;
      hasMore.value = customers.length < res.total;
    } catch (e) {
      final apiEx = ApiException.fromDioException(e);
      errorMessage.value = apiEx.message;
    } finally {
      isLoading.value = false;
      isMoreLoading.value = false;
    }
  }

  void loadNextPage() {
    if (!isLoading.value && !isMoreLoading.value && hasMore.value) {
      fetchCustomers(refresh: false);
    }
  }

  void onSearch(String query) {
    if (searchQuery.value != query) {
      searchQuery.value = query;
      fetchCustomers(refresh: true);
    }
  }

  Future<void> refreshList() => fetchCustomers(refresh: true);
}
