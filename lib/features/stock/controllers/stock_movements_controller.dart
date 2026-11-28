import 'package:get/get.dart';

import '../../../core/api/api_exception.dart';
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
    final targetPage = refresh ? 1 : _page + 1;

    if (targetPage == 1) {
      isLoading.value = true;
    } else {
      isMoreLoading.value = true;
    }
    errorMessage.value = null;

    try {
      final res = await _repository.getStockMovements(
        warehouseId: filterWarehouseId,
        productId: filterProductId,
        page: targetPage,
        limit: _limit,
      );

      if (targetPage == 1) {
        movements.value = res.items;
      } else {
        movements.addAll(res.items);
      }

      _page = targetPage;
      hasMore.value = movements.length < res.total;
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
      fetchMovements(refresh: false);
    }
  }

  Future<void> refreshList() => fetchMovements(refresh: true);
}
