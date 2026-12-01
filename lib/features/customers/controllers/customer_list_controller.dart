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
  final hasDuesOnly = false.obs;
  final sortBy = 'name'.obs; // name | dues

  int _page = 1;
  final int _limit = 20;
  final hasMore = false.obs;
  int _requestSeq = 0;

  @override
  void onInit() {
    super.onInit();
    fetchCustomers(refresh: true);
  }

  Future<void> fetchCustomers({bool refresh = false}) async {
    final targetPage = refresh ? 1 : _page + 1;
    final req = ++_requestSeq;
    final query = searchQuery.value;
    final dues = hasDuesOnly.value;
    final sort = sortBy.value;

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
        search: query,
        hasDues: dues,
        sort: sort,
      );

      final isStale = req != _requestSeq ||
          query != searchQuery.value ||
          dues != hasDuesOnly.value ||
          sort != sortBy.value;
      if (isStale) return;

      if (targetPage == 1) {
        customers.value = res.items;
      } else {
        customers.addAll(res.items);
      }

      _page = targetPage;
      hasMore.value = customers.length < res.total;
    } catch (e) {
      if (req != _requestSeq) return;
      final apiEx = ApiException.fromDioException(e);
      errorMessage.value = apiEx.message;
    } finally {
      if (req == _requestSeq) {
        isLoading.value = false;
        isMoreLoading.value = false;
      }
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

  void setHasDues(bool value) {
    if (hasDuesOnly.value != value) {
      hasDuesOnly.value = value;
      fetchCustomers(refresh: true);
    }
  }

  void setSort(String value) {
    if (sortBy.value != value) {
      sortBy.value = value;
      fetchCustomers(refresh: true);
    }
  }

  void applyFilters({bool? hasDues, String? sort}) {
    var changed = false;
    if (hasDues != null && hasDuesOnly.value != hasDues) {
      hasDuesOnly.value = hasDues;
      changed = true;
    }
    if (sort != null && sortBy.value != sort) {
      sortBy.value = sort;
      changed = true;
    }
    if (changed) fetchCustomers(refresh: true);
  }

  Future<void> refreshList() => fetchCustomers(refresh: true);
}
