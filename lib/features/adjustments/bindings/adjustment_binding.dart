import 'package:get/get.dart';

import '../../availability/repositories/availability_repository.dart';
import '../../stock/repositories/stock_repository.dart';
import '../controllers/adjustment_controller.dart';
import '../repositories/adjustment_repository.dart';

class AdjustmentBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<AdjustmentRepository>(() => AdjustmentRepository());
    Get.lazyPut<AvailabilityRepository>(() => AvailabilityRepository());
    Get.lazyPut<StockRepository>(() => StockRepository());
    Get.lazyPut<AdjustmentController>(() => AdjustmentController());
  }
}
