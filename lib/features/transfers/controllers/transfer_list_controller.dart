import 'package:get/get.dart';

import '../../../core/api/api_exception.dart';
import '../models/stock_transfer.dart';
import '../repositories/transfer_repository.dart';

class TransferListController extends GetxController {
  TransferListController({TransferRepository? repository})
      : _repository = repository ?? TransferRepository();

  final TransferRepository _repository;

  final transfers = <StockTransfer>[].obs;
  final isLoading = false.obs;
  final isMoreLoading = false.obs;
  final errorMessage = RxnString();
  final selectedStatus = 'all'.obs; // all, pending, approved, rejected, cancelled

  int _page = 1;
  final int _limit = 20;
  final hasMore = false.obs;

  @override
  void onInit() {
    super.onInit();
    fetchTransfers(refresh: true);
  }

  void filterByStatus(String status) {
    if (selectedStatus.value != status) {
      selectedStatus.value = status;
      fetchTransfers(refresh: true);
    }
  }

  Future<void> fetchTransfers({bool refresh = false}) async {
    final targetPage = refresh ? 1 : _page + 1;

    if (targetPage == 1) {
      isLoading.value = true;
    } else {
      isMoreLoading.value = true;
    }
    errorMessage.value = null;

    try {
      final res = await _repository.getStockTransfers(
        status: selectedStatus.value,
        page: targetPage,
        limit: _limit,
      );

      if (targetPage == 1) {
        transfers.value = res.items;
      } else {
        transfers.addAll(res.items);
      }

      _page = targetPage;
      hasMore.value = transfers.length < res.total;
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
      fetchTransfers(refresh: false);
    }
  }

  Future<void> refreshList() => fetchTransfers(refresh: true);
}
