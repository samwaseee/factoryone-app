import 'package:get/get.dart';

import '../controllers/create_transfer_controller.dart';
import '../controllers/transfer_detail_controller.dart';
import '../controllers/transfer_list_controller.dart';
import '../repositories/transfer_repository.dart';

class TransferBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<TransferRepository>(() => TransferRepository());
    Get.lazyPut<TransferListController>(() => TransferListController());
    Get.lazyPut<TransferDetailController>(() => TransferDetailController());
    Get.lazyPut<CreateTransferController>(() => CreateTransferController());
  }
}
