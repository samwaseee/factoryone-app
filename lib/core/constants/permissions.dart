import 'app_roles.dart';

class Permissions {
  const Permissions._();

  static bool canManageProducts(AppRole role) {
    return role == AppRole.warehouse_officer || role == AppRole.admin;
  }

  static bool canReceiveStock(AppRole role) {
    return role == AppRole.warehouse_officer || role == AppRole.admin;
  }

  static bool canAdjustStock(AppRole role) {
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

  static bool canRequestTransfers(AppRole role) {
    return role == AppRole.warehouse_officer || role == AppRole.admin;
  }

  static bool canViewTransfers(AppRole role) {
    return role == AppRole.warehouse_officer || role == AppRole.manager || role == AppRole.admin;
  }

  static bool canDecideApprovals(AppRole role) {
    return role == AppRole.manager || role == AppRole.admin || role == AppRole.hr_officer;
  }

  static bool canRequestLeave(AppRole role) {
    return true; // All authenticated employees can request leave
  }

  static bool canCancelTransfer(String? userId, int requestedBy, String status) {
    if (status.toLowerCase() != 'pending') return false;
    if (userId == null) return false;
    final parsed = int.tryParse(userId);
    return parsed != null && parsed == requestedBy;
  }

  static bool canReviewApproval(AppRole role, int? approvalId, String status) {
    if (status.toLowerCase() != 'pending') return false;
    if (approvalId == null) return false;
    return canDecideApprovals(role);
  }
}
