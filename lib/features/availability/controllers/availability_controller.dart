import 'package:get/get.dart';

import '../../../core/api/api_exception.dart';
import '../../stock/models/warehouse.dart';
import '../../stock/repositories/stock_repository.dart';
import '../models/stock_availability.dart';
import '../repositories/availability_repository.dart';

class AvailabilityController extends GetxController {
  AvailabilityController({
    AvailabilityRepository? repository,
    StockRepository? stockRepository,
  })  : _repository = repository ?? AvailabilityRepository(),
        _stockRepository = stockRepository ?? StockRepository();

  final AvailabilityRepository _repository;
  final StockRepository _stockRepository;

  final items = <StockAvailability>[].obs;
  final warehouses = <Warehouse>[].obs;
  final selectedWarehouse = Rxn<Warehouse>();

  final isLoading = false.obs;
  final isMoreLoading = false.obs;
  final isWarehousesLoading = false.obs;
  final errorMessage = RxnString();
  final searchQuery = ''.obs;

  int _page = 1;
  final int _limit = 20;
  final hasMore = false.obs;

  @override
  void onInit() {
    super.onInit();
    loadInitialData();
  }

  Future<void> loadInitialData() async {
    await fetchWarehouses();
    await fetchAvailability(refresh: true);
  }

  Future<void> fetchWarehouses() async {
    isWarehousesLoading.value = true;
    try {
      final list = await _stockRepository.getWarehouses();
      warehouses.value = list;
    } catch (_) {
      // Ignore warehouse fetch failure
    } finally {
      isWarehousesLoading.value = false;
    }
  }

  Future<void> fetchAvailability({bool refresh = false}) async {
    final targetPage = refresh ? 1 : _page + 1;

    if (targetPage == 1) {
      isLoading.value = true;
    } else {
      isMoreLoading.value = true;
    }
    errorMessage.value = null;

    try {
      final res = await _repository.getAvailability(
        warehouseId: selectedWarehouse.value?.id,
        search: searchQuery.value,
        page: targetPage,
        limit: _limit,
      );

      if (targetPage == 1) {
        items.value = res.items;
      } else {
        items.addAll(res.items);
      }

      _page = targetPage;
      hasMore.value = items.length < res.total;
    } catch (e) {
      final apiEx = ApiException.fromDioException(e);
      errorMessage.value = apiEx.message;
    } finally {
      isLoading.value = false;
      isMoreLoading.value = false;
    }
  }

  void selectWarehouse(Warehouse? warehouse) {
    if (selectedWarehouse.value?.id != warehouse?.id) {
      selectedWarehouse.value = warehouse;
      fetchAvailability(refresh: true);
    }
  }

  void onSearch(String query) {
    if (searchQuery.value != query) {
      searchQuery.value = query;
      fetchAvailability(refresh: true);
    }
  }

  void loadNextPage() {
    if (!isLoading.value && !isMoreLoading.value && hasMore.value) {
      fetchAvailability(refresh: false);
    }
  }

  Future<void> refreshList() => fetchAvailability(refresh: true);
}
