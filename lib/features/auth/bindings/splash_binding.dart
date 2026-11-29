import 'package:get/get.dart';

import '../../../core/utils/secure_token_storage.dart';
import '../controllers/auth_controller.dart';
import '../controllers/splash_controller.dart';
import '../repositories/auth_repository.dart';
import '../repositories/health_repository.dart';

class SplashBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<SecureTokenStorage>(() => const SecureTokenStorage());
    Get.lazyPut<HealthRepository>(() => HealthRepository());
    Get.lazyPut<AuthRepository>(
      () => AuthRepository(tokenStorage: Get.find<SecureTokenStorage>()),
    );
    Get.put<AuthController>(
      AuthController(
        repository: Get.find<AuthRepository>(),
        healthRepository: Get.find<HealthRepository>(),
      ),
      permanent: true,
    );
    Get.lazyPut<SplashController>(
      () => SplashController(
        Get.find<SecureTokenStorage>(),
        Get.find<AuthController>(),
        healthRepository: Get.find<HealthRepository>(),
      ),
    );
  }
}
