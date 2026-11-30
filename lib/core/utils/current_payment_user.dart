import 'package:get/get.dart';

import '../../features/auth/controllers/auth_controller.dart';

String currentPaymentUserId() {
  if (!Get.isRegistered<AuthController>()) return '';
  return Get.find<AuthController>().currentUser.value?.id ?? '';
}
