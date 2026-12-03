// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'app_routes.dart';
import 'core/constants/role_modules.dart';
import 'features/approvals/bindings/approval_binding.dart';
import 'features/approvals/views/approval_inbox_view.dart';
import 'features/audit/bindings/audit_binding.dart';
import 'features/audit/views/audit_log_view.dart';
import 'features/auth/bindings/auth_binding.dart';
import 'features/auth/bindings/splash_binding.dart';
import 'features/auth/views/login_view.dart';
import 'features/auth/views/register_view.dart';
import 'features/auth/views/splash_view.dart';
import 'features/availability/bindings/availability_binding.dart';
import 'features/availability/views/availability_view.dart';
import 'features/collections/bindings/collection_binding.dart';
import 'features/collections/views/collections_view.dart';
import 'features/customers/bindings/customer_binding.dart';
import 'features/customers/views/customer_list_view.dart';
import 'features/dashboard/bindings/dashboard_binding.dart';
import 'features/dashboard/views/coming_soon_view.dart';
import 'features/dashboard/views/dashboard_view.dart';
import 'features/leave/bindings/leave_binding.dart';
import 'features/leave/views/leave_view.dart';
import 'features/notifications/bindings/notification_binding.dart';
import 'features/notifications/views/notification_view.dart';
import 'features/orders/bindings/order_binding.dart';
import 'features/orders/views/order_list_view.dart';
import 'features/products/bindings/product_binding.dart';
import 'features/products/views/product_list_view.dart';
import 'features/stock/bindings/stock_binding.dart';
import 'features/stock/views/stock_movements_view.dart';
import 'features/stock/views/stock_view.dart';
import 'features/transfers/bindings/transfer_binding.dart';
import 'features/transfers/views/transfer_list_view.dart';
import 'features/users/bindings/user_binding.dart';
import 'features/users/views/user_list_view.dart';

abstract final class AppPages {
  static final pages = <GetPage<dynamic>>[
    GetPage<void>(
      name: AppRoutes.splash,
      page: () => const SplashView(),
      binding: SplashBinding(),
    ),
    GetPage<void>(
      name: AppRoutes.login,
      page: () => const LoginView(),
      binding: AuthBinding(),
    ),
    GetPage<void>(
      name: AppRoutes.register,
      page: () => const RegisterView(),
      binding: AuthBinding(),
    ),
    GetPage<void>(
      name: AppRoutes.dashboard,
      page: () => const DashboardView(),
      bindings: [
        DashboardBinding(),
        CustomerBinding(),
        StockBinding(),
        OrderBinding(),
        CollectionBinding(),
        AvailabilityBinding(),
        ProductBinding(),
        TransferBinding(),
        ApprovalBinding(),
        NotificationBinding(),
        LeaveBinding(),
        UserBinding(),
        AuditBinding(),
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
    GetPage<void>(
      name: AppRoutes.orders,
      page: () => const OrderListView(),
      binding: OrderBinding(),
    ),
    GetPage<void>(
      name: AppRoutes.collections,
      page: () => const CollectionsView(),
      binding: CollectionBinding(),
    ),
    GetPage<void>(
      name: AppRoutes.availability,
      page: () => const AvailabilityView(),
      binding: AvailabilityBinding(),
    ),
    GetPage<void>(
      name: AppRoutes.products,
      page: () => const ProductListView(),
      binding: ProductBinding(),
    ),
    GetPage<void>(
      name: AppRoutes.transfers,
      page: () => const TransferListView(),
      binding: TransferBinding(),
    ),
    GetPage<void>(
      name: AppRoutes.approvals,
      page: () => const ApprovalInboxView(),
      binding: ApprovalBinding(),
    ),
    GetPage<void>(
      name: AppRoutes.notifications,
      page: () => const NotificationView(),
      binding: NotificationBinding(),
    ),
    GetPage<void>(
      name: AppRoutes.leave,
      page: () => const LeaveView(),
      binding: LeaveBinding(),
    ),
    GetPage<void>(
      name: AppRoutes.users,
      page: () => const UserListView(),
      binding: UserBinding(),
    ),
    GetPage<void>(
      name: AppRoutes.audit,
      page: () => const AuditLogView(),
      binding: AuditBinding(),
    ),
    GetPage<void>(
      name: AppRoutes.comingSoon,
      page: () {
        final module = Get.arguments as ModuleItem? ??
            const ModuleItem(key: 'products', title: 'Products', icon: Icons.category_rounded);
        return ComingSoonView(module: module, onBack: () => Get.back());
      },
    ),
  ];
}
