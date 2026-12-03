// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'app_roles.dart';

class ModuleItem {
  const ModuleItem({
    required this.key,
    required this.title,
    required this.icon,
    this.isBuilt = false,
    this.description,
  });

  final String key;
  final String title;
  final IconData icon;
  final bool isBuilt;
  final String? description;

  static const List<ModuleItem> allModules = [
    ModuleItem(
      key: 'customers',
      title: 'Customers',
      icon: Icons.people_alt_rounded,
      isBuilt: true,
      description: 'Customer profiles, credit limits & total outstanding',
    ),
    ModuleItem(
      key: 'orders',
      title: 'Sales Orders',
      icon: Icons.shopping_bag_rounded,
      isBuilt: true,
      description: 'Create, confirm & track sales orders',
    ),
    ModuleItem(
      key: 'collections',
      title: 'Collections',
      icon: Icons.payments_rounded,
      isBuilt: true,
      description: 'Record customer payments and view ledger history',
    ),
    ModuleItem(
      key: 'availability',
      title: 'Stock Availability',
      icon: Icons.fact_check_rounded,
      isBuilt: true,
      description: 'Check real-time stock availability across warehouses',
    ),
    ModuleItem(
      key: 'stock',
      title: 'Stock Balances',
      icon: Icons.inventory_2_rounded,
      isBuilt: true,
      description: 'Warehouse stock levels and movement history',
    ),
    ModuleItem(
      key: 'products',
      title: 'Products',
      icon: Icons.category_rounded,
      isBuilt: true,
      description: 'Product catalog, pricing, and reorder levels',
    ),
    ModuleItem(
      key: 'transfers',
      title: 'Stock Transfers',
      icon: Icons.local_shipping_rounded,
      isBuilt: true,
      description: 'Request and manage inventory transfers between warehouses',
    ),
    ModuleItem(
      key: 'approvals',
      title: 'Approvals',
      icon: Icons.verified_user_rounded,
      isBuilt: true,
      description: 'Review and decide pending operational approvals',
    ),
    ModuleItem(
      key: 'leave',
      title: 'Leave Management',
      icon: Icons.event_note_rounded,
      isBuilt: true,
      description: 'Submit, track, and manage your leave requests',
    ),
    ModuleItem(
      key: 'users',
      title: 'Users',
      icon: Icons.manage_accounts_rounded,
      isBuilt: true,
      description: 'Approve sign-up requests and manage user roles',
    ),
    ModuleItem(
      key: 'audit',
      title: 'Audit Log',
      icon: Icons.fact_check_rounded,
      isBuilt: true,
      description: 'System activity and security audit trail',
    ),
  ];

  static ModuleItem findByKey(String key) {
    return allModules.firstWhere(
      (m) => m.key == key,
      orElse: () => ModuleItem(
        key: key,
        title: key,
        icon: Icons.widgets_outlined,
        isBuilt: false,
      ),
    );
  }
}

final Map<AppRole, List<ModuleItem>> roleModules = {
  AppRole.sales_officer: [
    ModuleItem.findByKey('customers'),
    ModuleItem.findByKey('orders'),
    ModuleItem.findByKey('collections'),
    ModuleItem.findByKey('availability'),
    ModuleItem.findByKey('leave'),
  ],
  AppRole.warehouse_officer: [
    ModuleItem.findByKey('stock'),
    ModuleItem.findByKey('products'),
    ModuleItem.findByKey('transfers'),
    ModuleItem.findByKey('leave'),
  ],
  AppRole.manager: [
    ModuleItem.findByKey('customers'),
    ModuleItem.findByKey('orders'),
    ModuleItem.findByKey('collections'),
    ModuleItem.findByKey('stock'),
    ModuleItem.findByKey('products'),
    ModuleItem.findByKey('transfers'),
    ModuleItem.findByKey('approvals'),
    ModuleItem.findByKey('leave'),
  ],
  AppRole.admin: [
    ModuleItem.findByKey('customers'),
    ModuleItem.findByKey('orders'),
    ModuleItem.findByKey('collections'),
    ModuleItem.findByKey('stock'),
    ModuleItem.findByKey('products'),
    ModuleItem.findByKey('transfers'),
    ModuleItem.findByKey('approvals'),
    ModuleItem.findByKey('users'),
    ModuleItem.findByKey('audit'),
  ],
  AppRole.employee: [
    ModuleItem.findByKey('leave'),
  ],
  AppRole.hr_officer: [
    ModuleItem.findByKey('approvals'),
    ModuleItem.findByKey('leave'),
  ],
  AppRole.transporter: [],
};
