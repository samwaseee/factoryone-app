import 'package:get/get.dart';

import '../../../core/api/api_exception.dart';
import '../models/product.dart';
import '../repositories/product_repository.dart';

class ProductListController extends GetxController {
  ProductListController({ProductRepository? repository})
      : _repository = repository ?? ProductRepository();

  final ProductRepository _repository;

  final products = <Product>[].obs;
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
    fetchProducts(refresh: true);
  }

  Future<void> fetchProducts({bool refresh = false}) async {
    final targetPage = refresh ? 1 : _page + 1;

    if (targetPage == 1) {
      isLoading.value = true;
    } else {
      isMoreLoading.value = true;
    }
    errorMessage.value = null;

    try {
      final res = await _repository.getProducts(
        page: targetPage,
        limit: _limit,
        search: searchQuery.value,
      );

      if (targetPage == 1) {
        products.value = res.items;
      } else {
        products.addAll(res.items);
      }

      _page = targetPage;
      hasMore.value = products.length < res.total;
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
      fetchProducts(refresh: false);
    }
  }

  void onSearch(String query) {
    if (searchQuery.value != query) {
      searchQuery.value = query;
      fetchProducts(refresh: true);
    }
  }

  Future<void> refreshList() => fetchProducts(refresh: true);
}
