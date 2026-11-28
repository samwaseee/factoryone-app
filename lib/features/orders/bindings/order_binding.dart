import 'package:get/get.dart';

import '../controllers/create_order_controller.dart';
import '../controllers/order_detail_controller.dart';
import '../controllers/order_list_controller.dart';
import '../repositories/order_repository.dart';

class OrderBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<OrderRepository>(() => OrderRepository());
    Get.lazyPut<OrderListController>(() => OrderListController());
    Get.lazyPut<OrderDetailController>(() => OrderDetailController());
    Get.lazyPut<CreateOrderController>(() => CreateOrderController());
  }
}
