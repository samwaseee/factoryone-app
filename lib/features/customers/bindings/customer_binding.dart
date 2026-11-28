import 'package:get/get.dart';

import '../controllers/customer_detail_controller.dart';
import '../controllers/customer_form_controller.dart';
import '../controllers/customer_list_controller.dart';
import '../repositories/customer_repository.dart';

class CustomerBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<CustomerRepository>(() => CustomerRepository());
    Get.lazyPut<CustomerListController>(() => CustomerListController());
    Get.lazyPut<CustomerDetailController>(() => CustomerDetailController());
    Get.lazyPut<CustomerFormController>(() => CustomerFormController());
  }
}
