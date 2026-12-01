import 'package:get/get.dart';

import '../controllers/leave_controller.dart';
import '../repositories/leave_repository.dart';

class LeaveBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<LeaveRepository>(() => LeaveRepository());
    Get.lazyPut<LeaveController>(() => LeaveController());
  }
}
