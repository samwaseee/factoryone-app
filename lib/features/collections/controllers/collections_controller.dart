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

  int? filterCustomerId;
  int? filterOrderId;

  int _page = 1;
  final int _limit = 20;
  final hasMore = false.obs;

  @override
  void onInit() {
    super.onInit();
    fetchPayments(refresh: true);
  }

  Future<void> fetchPayments({bool refresh = false}) async {
    final targetPage = refresh ? 1 : _page + 1;

    if (targetPage == 1) {
      isLoading.value = true;
    } else {
      isMoreLoading.value = true;
    }
    errorMessage.value = null;

    try {
      final res = await _repository.getPayments(
        customerId: filterCustomerId,
        orderId: filterOrderId,
        page: targetPage,
        limit: _limit,
      );

      if (targetPage == 1) {
        payments.value = res.items;
      } else {
        payments.addAll(res.items);
      }

      _page = targetPage;
      hasMore.value = payments.length < res.total;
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
      fetchPayments(refresh: false);
    }
  }

  Future<void> refreshList() => fetchPayments(refresh: true);
}
