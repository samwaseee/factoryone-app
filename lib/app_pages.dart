import 'package:get/get.dart';

import 'app_routes.dart';
import 'features/auth/bindings/auth_binding.dart';
import 'features/auth/views/login_view.dart';
import 'features/auth/views/splash_view.dart';
import 'features/customers/bindings/customer_binding.dart';
import 'features/customers/views/customer_list_view.dart';
import 'features/dashboard/bindings/dashboard_binding.dart';
import 'features/dashboard/views/dashboard_view.dart';
import 'features/stock/bindings/stock_binding.dart';
import 'features/stock/views/stock_movements_view.dart';
import 'features/stock/views/stock_view.dart';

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
      bindings: [
        DashboardBinding(),
        CustomerBinding(),
        StockBinding(),
      ],
    ),
    GetPage<void>(
      name: AppRoutes.customers,
      page: () => const CustomerListView(),
      binding: CustomerBinding(),
    ),
    GetPage<void>(
      name: AppRoutes.stock,
      page: () => const StockView(),
      binding: StockBinding(),
    ),
    GetPage<void>(
      name: AppRoutes.stockMovements,
      page: () => const StockMovementsView(),
      binding: StockBinding(),
    ),
  ];
}
