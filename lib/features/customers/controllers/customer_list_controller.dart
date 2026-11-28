import 'package:get/get.dart';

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
    fetchCustomers();
  }

  Future<void> fetchCustomers({bool refresh = false}) async {
    if (refresh) {
      _page = 1;
      hasMore.value = true;
    }

    if (_page == 1) {
      isLoading.value = true;
    } else {
      isMoreLoading.value = true;
    }
    errorMessage.value = null;

    try {
      final res = await _repository.getCustomers(
        page: _page,
        limit: _limit,
        search: searchQuery.value,
      );

      if (_page == 1) {
        customers.value = res.items;
      } else {
        customers.addAll(res.items);
      }

      hasMore.value = customers.length < res.total;
    } catch (e) {
      errorMessage.value = e.toString().replaceAll('Exception: ', '');
    } finally {
      isLoading.value = false;
      isMoreLoading.value = false;
    }
  }

  void loadNextPage() {
    if (!isLoading.value && !isMoreLoading.value && hasMore.value) {
      _page++;
      fetchCustomers();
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
