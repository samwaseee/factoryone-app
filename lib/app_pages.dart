import 'package:get/get.dart';

import 'app_routes.dart';
import 'features/auth/bindings/auth_binding.dart';
import 'features/auth/views/login_view.dart';
import 'features/auth/views/splash_view.dart';
import 'features/dashboard/bindings/dashboard_binding.dart';
import 'features/dashboard/views/dashboard_view.dart';

abstract final class AppPages {
  static final pages = <GetPage<dynamic>>[
    GetPage<void>(
      name: AppRoutes.splash,
      page: () => const SplashView(),
      binding: AuthBinding(),
    ),
    GetPage<void>(
      name: AppRoutes.login,
      page: () => const LoginView(),
      binding: AuthBinding(),
    ),
    GetPage<void>(
      name: AppRoutes.dashboard,
      page: () => const DashboardView(),
      binding: DashboardBinding(),
    ),
  ];
}
