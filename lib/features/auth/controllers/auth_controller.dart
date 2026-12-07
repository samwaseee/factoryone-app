import 'package:get/get.dart';

import '../../../app_routes.dart';
import '../../../core/api/api_exception.dart';
import '../../../core/constants/app_config.dart';
import '../../../core/utils/payment_request.dart';
import '../../../core/utils/server_wakeup.dart';
import '../../adjustments/controllers/adjustment_controller.dart';
import '../../approvals/controllers/approval_list_controller.dart';
import '../../audit/controllers/audit_controller.dart';
import '../../availability/controllers/availability_controller.dart';
import '../../collections/controllers/collections_controller.dart';
import '../../collections/controllers/receive_payment_controller.dart';
import '../../customers/controllers/customer_detail_controller.dart';
import '../../customers/controllers/customer_list_controller.dart';
import '../../leave/controllers/leave_controller.dart';
import '../../orders/controllers/create_order_controller.dart';
import '../../orders/controllers/order_detail_controller.dart';
import '../../orders/controllers/order_list_controller.dart';
import '../../products/controllers/product_list_controller.dart';
import '../../stock/controllers/stock_controller.dart';
import '../../transfers/controllers/transfer_list_controller.dart';
import '../../users/controllers/user_list_controller.dart';
import '../models/user.dart';
import '../repositories/auth_repository.dart';
import '../repositories/health_repository.dart';

enum CurrentUserResult {
  ok,
  unauthorized,
  unreachable;

  bool get isOk => this == CurrentUserResult.ok;
  bool get isUnauthorized => this == CurrentUserResult.unauthorized;
  bool get isUnreachable => this == CurrentUserResult.unreachable;
}

enum ServerStatus {
  checking,
  ready,
  unreachable;

  bool get isChecking => this == ServerStatus.checking;
  bool get isReady => this == ServerStatus.ready;
  bool get isUnreachable => this == ServerStatus.unreachable;
}

class AuthController extends GetxController {
  AuthController({
    AuthRepository? repository,
    HealthRepository? healthRepository,
    this.sleep,
  })  : _repository = repository ?? AuthRepository(),
        _healthRepository = healthRepository ?? HealthRepository();

  final AuthRepository _repository;
  final HealthRepository _healthRepository;
  final Future<void> Function(Duration)? sleep;

  final currentUser = Rxn<User>();
  final isLoading = false.obs;
  final registerIsLoading = false.obs;

  final loginErrorMessage = RxnString();
  final authErrorCode = RxnString();
  final registerErrorMessage = RxnString();

  // Backward compatibility getters/setters for legacy code/tests
  RxnString get errorMessage => loginErrorMessage;
  set errorMessage(RxnString val) {
    loginErrorMessage.value = val.value;
  }

  void clearLoginErrors() {
    loginErrorMessage.value = null;
    authErrorCode.value = null;
  }

  void clearRegisterErrors() {
    registerErrorMessage.value = null;
  }

  void clearErrors() {
    clearLoginErrors();
    clearRegisterErrors();
  }

  void clearUserSessionData() {
    PendingPaymentRequestStore.instance.clearAll();

    _deleteRegistered<CustomerListController>();
    _deleteRegistered<CustomerDetailController>();
    _deleteRegistered<OrderListController>();
    _deleteRegistered<OrderDetailController>();
    _deleteRegistered<CreateOrderController>();
    _deleteRegistered<CollectionsController>();
    _deleteRegistered<ReceivePaymentController>();
    _deleteRegistered<ProductListController>();
    _deleteRegistered<StockController>();
    _deleteRegistered<TransferListController>();
    _deleteRegistered<UserListController>();
    _deleteRegistered<AuditController>();
    _deleteRegistered<ApprovalListController>();
    _deleteRegistered<LeaveController>();
    _deleteRegistered<AvailabilityController>();
    _deleteRegistered<AdjustmentController>();
  }

  void _deleteRegistered<S>({String? tag}) {
    if (Get.isRegistered<S>(tag: tag)) {
      Get.delete<S>(tag: tag, force: true);
    }
  }

  final serverStatus = ServerStatus.checking.obs;

  Future<void> wakeServer({
    int maxAttempts = 6,
    Duration delay = const Duration(seconds: 8),
    Future<void> Function(Duration)? sleepFn,
  }) async {
    if (AppConfig.isApiBaseUrlMissing) {
      serverStatus.value = ServerStatus.unreachable;
      return;
    }

    serverStatus.value = ServerStatus.checking;
    final ok = await waitForServer(
      _healthRepository.checkHealth,
      maxAttempts: maxAttempts,
      delay: delay,
      sleep: sleepFn ?? sleep,
    );
    serverStatus.value = ok ? ServerStatus.ready : ServerStatus.unreachable;
  }

  Future<CurrentUserResult> fetchCurrentUser() async {
    try {
      final user = await _repository.me();
      currentUser.value = user;
      return CurrentUserResult.ok;
    } catch (e) {
      currentUser.value = null;
      final apiEx = ApiException.fromDioException(e);
      if (apiEx.statusCode == 401) {
        return CurrentUserResult.unauthorized;
      }
      return CurrentUserResult.unreachable;
    }
  }

  Future<void> login(String email, String password) async {
    isLoading.value = true;
    loginErrorMessage.value = null;
    authErrorCode.value = null;

    try {
      final user = await _repository.login(email.trim(), password);
      clearUserSessionData();
      currentUser.value = user;
      Get.offAllNamed<void>(AppRoutes.dashboard);
    } catch (e) {
      final apiEx = ApiException.fromDioException(e);
      if (apiEx.statusCode == 403 && apiEx.code != null) {
        authErrorCode.value = apiEx.code;
        if (apiEx.code == 'ACCOUNT_PENDING') {
          loginErrorMessage.value = 'Your account is waiting for admin approval.';
        } else if (apiEx.code == 'ACCOUNT_REJECTED') {
          loginErrorMessage.value = 'Your sign-up request was not approved. Contact your administrator.';
        } else if (apiEx.code == 'ACCOUNT_DISABLED') {
          loginErrorMessage.value = 'This account has been disabled. Contact your administrator.';
        } else {
          loginErrorMessage.value = apiEx.message;
        }
      } else {
        loginErrorMessage.value = apiEx.message;
      }
    } finally {
      isLoading.value = false;
    }
  }

  Future<String?> register({
    required String name,
    required String email,
    String? phone,
    required String password,
    String? note,
  }) async {
    registerIsLoading.value = true;
    registerErrorMessage.value = null;
    try {
      final message = await _repository.register(
        name: name,
        email: email,
        phone: phone,
        password: password,
        note: note,
      );
      return message;
    } catch (e) {
      final apiEx = ApiException.fromDioException(e);
      registerErrorMessage.value = apiEx.message;
      return null;
    } finally {
      registerIsLoading.value = false;
    }
  }

  Future<void> logout() async {
    isLoading.value = true;
    try {
      await _repository.logout();
    } finally {
      isLoading.value = false;
      Get.offAllNamed<void>(AppRoutes.login);
    }
  }
}
