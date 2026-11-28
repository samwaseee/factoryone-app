import 'package:get/get.dart';

import '../../../core/api/api_exception.dart';
import '../models/stock_item.dart';
import '../models/warehouse.dart';
import '../repositories/stock_repository.dart';

class StockController extends GetxController {
  StockController({StockRepository? repository})
      : _repository = repository ?? StockRepository();

  final StockRepository _repository;

  final warehouses = <Warehouse>[].obs;
  final selectedWarehouse = Rxn<Warehouse>();
  final stockItems = <StockItem>[].obs;

  final isLoading = false.obs;
  final isMoreLoading = false.obs;
  final isWarehousesLoading = false.obs;
  final errorMessage = RxnString();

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
    await fetchStock(refresh: true);
  }

  Future<void> fetchWarehouses() async {
    isWarehousesLoading.value = true;
    try {
      final list = await _repository.getWarehouses();
      warehouses.value = list;
    } catch (_) {
      // Ignore
    } finally {
      isWarehousesLoading.value = false;
    }
  }

  Future<void> fetchStock({bool refresh = false}) async {
    final targetPage = refresh ? 1 : _page + 1;

    if (targetPage == 1) {
      isLoading.value = true;
    } else {
      isMoreLoading.value = true;
    }
    errorMessage.value = null;

    try {
      final res = await _repository.getStock(
        warehouseId: selectedWarehouse.value?.id,
        page: targetPage,
        limit: _limit,
      );

      if (targetPage == 1) {
        stockItems.value = res.items;
      } else {
        stockItems.addAll(res.items);
      }

      _page = targetPage;
      hasMore.value = stockItems.length < res.total;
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
      fetchStock(refresh: true);
    }
  }

  void loadNextPage() {
    if (!isLoading.value && !isMoreLoading.value && hasMore.value) {
      fetchStock(refresh: false);
    }
  }

  Future<void> refreshList() => fetchStock(refresh: true);
}
