import 'package:get/get.dart';

import '../controllers/product_form_controller.dart';
import '../controllers/product_list_controller.dart';
import '../repositories/product_repository.dart';

class ProductBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<ProductRepository>(() => ProductRepository());
    Get.lazyPut<ProductListController>(() => ProductListController());
    Get.lazyPut<ProductFormController>(() => ProductFormController());
  }
}
