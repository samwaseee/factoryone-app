import 'package:get/get.dart';

import '../../../core/constants/app_roles.dart';
import '../../../core/constants/role_modules.dart';
import '../../auth/controllers/auth_controller.dart';
import '../../auth/models/user.dart';

class DashboardController extends GetxController {
  final AuthController authController = Get.find<AuthController>();

  final selectedIndex = 0.obs;
  final activeModule = Rxn<ModuleItem>();

  User? get currentUser => authController.currentUser.value;

  AppRole get currentRole => currentUser?.role ?? AppRole.employee;

  List<ModuleItem> get accessibleModules => roleModules[currentRole] ?? [];

  void selectTab(int index) {
    selectedIndex.value = index;
    if (index == 0) {
      activeModule.value = null;
    } else {
      final navModules = _bottomNavModules();
      final moduleIndex = index - 1;
      if (moduleIndex >= 0 && moduleIndex < navModules.length) {
        activeModule.value = navModules[moduleIndex];
      }
    }
  }

  void openModule(ModuleItem module) {
    activeModule.value = module;
    final navModules = _bottomNavModules();
    final navIndex = navModules.indexWhere((m) => m.key == module.key);
    if (navIndex != -1) {
      selectedIndex.value = navIndex + 1;
    }
  }

  void backToHomeGrid() {
    activeModule.value = null;
    selectedIndex.value = 0;
  }

  List<ModuleItem> _bottomNavModules() {
    return accessibleModules.take(3).toList();
  }
}
