import 'package:get/get.dart';

import '../../../app_routes.dart';
import '../../../core/constants/app_roles.dart';
import '../../../core/constants/role_modules.dart';
import '../../auth/controllers/auth_controller.dart';
import '../../auth/models/user.dart';

class DashboardController extends GetxController {
  final AuthController authController = Get.find<AuthController>();

  User? get currentUser => authController.currentUser.value;

  AppRole get currentRole => currentUser?.role ?? AppRole.employee;

  List<ModuleItem> get accessibleModules => roleModules[currentRole] ?? [];

  void openModule(ModuleItem module) {
    switch (module.key) {
      case 'customers':
        Get.toNamed<void>(AppRoutes.customers);
        break;
      case 'stock':
        Get.toNamed<void>(AppRoutes.stock);
        break;
      case 'orders':
        Get.toNamed<void>(AppRoutes.orders);
        break;
      case 'collections':
        Get.toNamed<void>(AppRoutes.collections);
        break;
      case 'availability':
        Get.toNamed<void>(AppRoutes.availability);
        break;
      case 'products':
        Get.toNamed<void>(AppRoutes.products);
        break;
      default:
        Get.toNamed<void>(AppRoutes.comingSoon, arguments: module);
        break;
    }
  }
}
