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
      isBuilt: false,
      description: 'Product catalog, pricing, and reorder levels',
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
  ],
  AppRole.warehouse_officer: [
    ModuleItem.findByKey('stock'),
    ModuleItem.findByKey('products'),
  ],
  AppRole.manager: [
    ModuleItem.findByKey('customers'),
    ModuleItem.findByKey('orders'),
    ModuleItem.findByKey('collections'),
    ModuleItem.findByKey('stock'),
    ModuleItem.findByKey('products'),
  ],
  AppRole.admin: [
    ModuleItem.findByKey('customers'),
    ModuleItem.findByKey('orders'),
    ModuleItem.findByKey('collections'),
    ModuleItem.findByKey('stock'),
    ModuleItem.findByKey('products'),
  ],
  AppRole.employee: [],
  AppRole.hr_officer: [],
  AppRole.transporter: [],
};
