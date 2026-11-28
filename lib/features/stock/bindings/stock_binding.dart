import 'package:get/get.dart';

import '../controllers/stock_controller.dart';
import '../controllers/stock_movements_controller.dart';
import '../repositories/stock_repository.dart';

class StockBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<StockRepository>(() => StockRepository());
    Get.lazyPut<StockController>(() => StockController());
    Get.lazyPut<StockMovementsController>(() => StockMovementsController());
  }
}
