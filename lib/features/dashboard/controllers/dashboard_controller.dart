import 'package:get/get.dart';

import '../../../app_routes.dart';
import '../../../core/api/api_exception.dart';
import '../../../core/constants/app_roles.dart';
import '../../../core/constants/role_modules.dart';
import '../../approvals/repositories/approval_repository.dart';
import '../../auth/controllers/auth_controller.dart';
import '../../auth/models/user.dart';
import '../../notifications/controllers/notification_controller.dart';
import '../models/admin_overview.dart';
import '../models/dashboard_summary.dart';
import '../repositories/dashboard_repository.dart';

class DashboardController extends GetxController {
  DashboardController({DashboardRepository? repository, ApprovalRepository? approvalRepository})
      : _dashboardRepository = repository ?? DashboardRepository(),
        _approvalRepository = approvalRepository ?? ApprovalRepository();

  final AuthController authController = Get.find<AuthController>();
  late final NotificationController notificationController = Get.isRegistered<NotificationController>()
      ? Get.find<NotificationController>()
      : Get.put(NotificationController());
  final ApprovalRepository _approvalRepository;
  final DashboardRepository _dashboardRepository;

  final pendingApprovalsCount = 0.obs;
  final summary = Rxn<DashboardSummary>();
  final isLoadingSummary = false.obs;
  final summaryError = RxnString();

  final adminOverview = Rxn<AdminOverview>();
  final isLoadingAdminOverview = false.obs;
  final adminOverviewError = RxnString();

  @override
  void onInit() {
    super.onInit();
    notificationController.fetchUnreadCount();
    _fetchPendingApprovalsCount();
    if (currentRole == AppRole.admin) {
      fetchAdminOverview();
      fetchDashboardSummary().catchError((_) {}); // Business snapshot - hide failure silently
    } else {
      fetchDashboardSummary();
    }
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

  Future<void> fetchDashboardSummary() async {
    isLoadingSummary.value = true;
    summaryError.value = null;
    try {
      final data = await _dashboardRepository.getSummary();
      summary.value = data;
    } catch (e) {
      final apiEx = ApiException.fromDioException(e);
      summaryError.value = apiEx.message;
    } finally {
      isLoadingSummary.value = false;
    }
  }

  Future<void> fetchAdminOverview() async {
    isLoadingAdminOverview.value = true;
    adminOverviewError.value = null;
    try {
      final data = await _dashboardRepository.getAdminOverview();
      adminOverview.value = data;
    } catch (e) {
      final apiEx = ApiException.fromDioException(e);
      adminOverviewError.value = apiEx.message;
    } finally {
      isLoadingAdminOverview.value = false;
    }
  }

  Future<void> refreshDashboard() async {
    await notificationController.refreshList();
    await _fetchPendingApprovalsCount();
    if (currentRole == AppRole.admin) {
      await fetchAdminOverview();
      try {
        await fetchDashboardSummary();
      } catch (_) {}
    } else {
      await fetchDashboardSummary();
    }
  }

  User? get currentUser => authController.currentUser.value;

  AppRole get currentRole => currentUser?.role ?? AppRole.employee;

  List<ModuleItem> get accessibleModules => roleModules[currentRole] ?? [];

  bool get canViewCustomers => accessibleModules.any((m) => m.key == 'customers');

  Future<void> openCustomersWithDues() async {
    if (!canViewCustomers) return;
    await Get.toNamed<void>(
      AppRoutes.customers,
      arguments: {'hasDues': true, 'sort': 'dues'},
    );
    await refreshDashboard();
  }

  void openModule(ModuleItem module) async {
    switch (module.key) {
      case 'customers':
        await Get.toNamed<void>(AppRoutes.customers);
        break;
      case 'stock':
        await Get.toNamed<void>(AppRoutes.stock);
        break;
      case 'orders':
        await Get.toNamed<void>(AppRoutes.orders);
        break;
      case 'collections':
        await Get.toNamed<void>(AppRoutes.collections);
        break;
      case 'availability':
        await Get.toNamed<void>(AppRoutes.availability);
        break;
      case 'products':
        await Get.toNamed<void>(AppRoutes.products);
        break;
      case 'transfers':
        await Get.toNamed<void>(AppRoutes.transfers);
        break;
      case 'approvals':
        await Get.toNamed<void>(AppRoutes.approvals);
        break;
      case 'leave':
        await Get.toNamed<void>(AppRoutes.leave);
        break;
      case 'users':
        await Get.toNamed<void>(AppRoutes.users);
        break;
      case 'audit':
        await Get.toNamed<void>(AppRoutes.audit);
        break;
      default:
        await Get.toNamed<void>(AppRoutes.comingSoon, arguments: module);
        break;
    }
    if (currentRole == AppRole.admin) {
      await fetchAdminOverview();
      try {
        await fetchDashboardSummary();
      } catch (_) {}
    } else {
      await fetchDashboardSummary();
    }
    await _fetchPendingApprovalsCount();
    await notificationController.fetchUnreadCount();
  }

  Future<void> openNotifications() async {
    await Get.toNamed<void>(AppRoutes.notifications);
    notificationController.fetchUnreadCount();
    if (currentRole == AppRole.admin) {
      await fetchAdminOverview();
    } else {
      await fetchDashboardSummary();
    }
  }
}
