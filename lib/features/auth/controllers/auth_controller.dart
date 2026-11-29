import 'package:get/get.dart';

import '../../../app_routes.dart';
import '../../../core/constants/app_config.dart';
import '../models/user.dart';
import '../repositories/auth_repository.dart';

class AuthController extends GetxController {
  AuthController({AuthRepository? repository})
      : _repository = repository ?? AuthRepository();

  final AuthRepository _repository;

  final currentUser = Rxn<User>();
  final isLoading = false.obs;
  final isDemoLoading = false.obs;
  final errorMessage = RxnString();
  final demoError = RxnString();
  final demoAccounts = <DemoAccount>[].obs;

  @override
  void onInit() {
    super.onInit();
    if (AppConfig.showDemoAccounts) {
      fetchDemoAccounts();
    }
  }

  Future<void> fetchDemoAccounts() async {
    if (!AppConfig.showDemoAccounts) return;
    isDemoLoading.value = true;
    demoError.value = null;
    try {
      final accounts = await _repository.demoAccounts();
      demoAccounts.value = accounts;
    } catch (e) {
      demoError.value = e.toString().replaceAll('Exception: ', '');
      demoAccounts.clear();
    } finally {
      isDemoLoading.value = false;
    }
  }

  Future<bool> fetchCurrentUser() async {
    try {
      final user = await _repository.me();
      currentUser.value = user;
      return true;
    } catch (_) {
      currentUser.value = null;
      return false;
    }
  }

  Future<void> login(String email, String password) async {
    isLoading.value = true;
    errorMessage.value = null;

    try {
      final user = await _repository.login(email.trim(), password);
      currentUser.value = user;
      Get.offAllNamed<void>(AppRoutes.dashboard);
    } catch (e) {
      errorMessage.value = e.toString().replaceAll('Exception: ', '');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> logout() async {
    isLoading.value = true;
    try {
      await _repository.logout();
    } finally {
      currentUser.value = null;
      isLoading.value = false;
      Get.offAllNamed<void>(AppRoutes.login);
    }
  }
}
