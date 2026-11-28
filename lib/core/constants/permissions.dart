import 'app_roles.dart';

class Permissions {
  const Permissions._();

  static bool canManageProducts(AppRole role) {
    return role == AppRole.warehouse_officer || role == AppRole.admin;
  }

  static bool canReceiveStock(AppRole role) {
    return role == AppRole.warehouse_officer || role == AppRole.admin;
  }

  static bool canManageCustomers(AppRole role) {
    return role == AppRole.sales_officer || role == AppRole.manager || role == AppRole.admin;
  }

  static bool canCreateOrders(AppRole role) {
    return role == AppRole.sales_officer || role == AppRole.manager || role == AppRole.admin;
  }

  static bool canRecordPayments(AppRole role) {
    return role == AppRole.sales_officer || role == AppRole.manager || role == AppRole.admin;
  }
}
