import 'package:get/get.dart';

import '../controllers/availability_controller.dart';
import '../repositories/availability_repository.dart';

class AvailabilityBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<AvailabilityRepository>(() => AvailabilityRepository());
    Get.lazyPut<AvailabilityController>(() => AvailabilityController());
  }
}
