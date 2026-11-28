import 'package:get/get.dart';

import '../models/stock_movement.dart';
import '../repositories/stock_repository.dart';

class StockMovementsController extends GetxController {
  StockMovementsController({StockRepository? repository})
      : _repository = repository ?? StockRepository();

  final StockRepository _repository;

  final movements = <StockMovement>[].obs;
  final isLoading = false.obs;
  final isMoreLoading = false.obs;
  final errorMessage = RxnString();

  int? filterWarehouseId;
  int? filterProductId;
  String? filterProductName;
  String? filterWarehouseName;

  int _page = 1;
  final int _limit = 20;
  final hasMore = false.obs;

  void initFilters({
    int? warehouseId,
    int? productId,
    String? productName,
    String? warehouseName,
  }) {
    filterWarehouseId = warehouseId;
    filterProductId = productId;
    filterProductName = productName;
    filterWarehouseName = warehouseName;
    fetchMovements(refresh: true);
  }

  Future<void> fetchMovements({bool refresh = false}) async {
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
      final res = await _repository.getStockMovements(
        warehouseId: filterWarehouseId,
        productId: filterProductId,
        page: _page,
        limit: _limit,
      );

      if (_page == 1) {
        movements.value = res.items;
      } else {
        movements.addAll(res.items);
      }

      hasMore.value = movements.length < res.total;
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
      fetchMovements();
    }
  }

  Future<void> refreshList() => fetchMovements(refresh: true);
}
