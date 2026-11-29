import 'package:get/get.dart';

import '../../../core/api/api_exception.dart';
import '../models/stock_transfer.dart';
import '../repositories/transfer_repository.dart';

class TransferDetailController extends GetxController {
  TransferDetailController({TransferRepository? repository})
      : _repository = repository ?? TransferRepository();

  final TransferRepository _repository;

  final transfer = Rxn<StockTransfer>();
  final isLoading = false.obs;
  final isActionLoading = false.obs;
  final errorMessage = RxnString();

  int? currentTransferId;

  Future<void> fetchTransferDetails(int id) async {
    currentTransferId = id;
    isLoading.value = true;
    errorMessage.value = null;

    try {
      final data = await _repository.getStockTransferDetails(id);
      transfer.value = data;
    } catch (e) {
      final apiEx = ApiException.fromDioException(e);
      errorMessage.value = apiEx.message;
    } finally {
      isLoading.value = false;
    }
  }

  Future<ApiException?> cancelTransfer() async {
    if (currentTransferId == null) return null;
    isActionLoading.value = true;
    try {
      final updated = await _repository.cancelStockTransfer(currentTransferId!);
      transfer.value = updated;
      await fetchTransferDetails(currentTransferId!);
      return null;
    } catch (e) {
      return ApiException.fromDioException(e);
    } finally {
      isActionLoading.value = false;
    }
  }

  Future<void> refreshDetails() async {
    if (currentTransferId != null) {
      await fetchTransferDetails(currentTransferId!);
    }
  }
}
