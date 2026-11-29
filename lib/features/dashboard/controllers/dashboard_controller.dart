import 'package:get/get.dart';

import '../../../app_routes.dart';
import '../../../core/constants/app_roles.dart';
import '../../../core/constants/role_modules.dart';
import '../../approvals/repositories/approval_repository.dart';
import '../../auth/controllers/auth_controller.dart';
import '../../auth/models/user.dart';
import '../../notifications/controllers/notification_controller.dart';

class DashboardController extends GetxController {
  final AuthController authController = Get.find<AuthController>();
  late final NotificationController notificationController;
  final ApprovalRepository _approvalRepository = ApprovalRepository();

  final pendingApprovalsCount = 0.obs;

  @override
  void onInit() {
    super.onInit();
    notificationController = Get.put(NotificationController());
    notificationController.fetchUnreadCount();
    _fetchPendingApprovalsCount();
  }

  Future<void> _fetchPendingApprovalsCount() async {
    if (accessibleModules.any((m) => m.key == 'approvals')) {
      try {
        final list = await _approvalRepository.getPendingApprovals();
        pendingApprovalsCount.value = list.length;
      } catch (_) {
        // Ignore
      }
    }
  }

  User? get currentUser => authController.currentUser.value;

  AppRole get currentRole => currentUser?.role ?? AppRole.employee;

  List<ModuleItem> get accessibleModules => roleModules[currentRole] ?? [];

  void openModule(ModuleItem module) async {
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
      case 'transfers':
        Get.toNamed<void>(AppRoutes.transfers);
        break;
      case 'approvals':
        await Get.toNamed<void>(AppRoutes.approvals);
        _fetchPendingApprovalsCount();
        break;
      default:
        Get.toNamed<void>(AppRoutes.comingSoon, arguments: module);
        break;
    }
  }

  Future<void> openNotifications() async {
    await Get.toNamed<void>(AppRoutes.notifications);
    notificationController.fetchUnreadCount();
  }
}
