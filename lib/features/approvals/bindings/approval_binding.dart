import 'package:get/get.dart';

import '../controllers/approval_detail_controller.dart';
import '../controllers/approval_list_controller.dart';
import '../repositories/approval_repository.dart';

class ApprovalBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<ApprovalRepository>(() => ApprovalRepository());
    Get.lazyPut<ApprovalListController>(() => ApprovalListController());
    Get.lazyPut<ApprovalDetailController>(() => ApprovalDetailController());
  }
}
