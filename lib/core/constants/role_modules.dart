// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'app_roles.dart';

enum ModuleKey {
  attendance('attendance'),
  leave('leave'),
  approvals('approvals'),
  transport('transport'),
  inventory('inventory'),
  sales('sales'),
  reports('reports');

  const ModuleKey(this.value);

  final String value;
}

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
      key: 'attendance',
      title: 'Attendance',
      icon: Icons.calendar_today_rounded,
      isBuilt: false,
      description: 'Track staff shifts, attendance logs & clock-ins',
    ),
    ModuleItem(
      key: 'leave',
      title: 'Leave Requests',
      icon: Icons.event_available_rounded,
      isBuilt: false,
      description: 'Apply for and manage employee leave requests',
    ),
    ModuleItem(
      key: 'approvals',
      title: 'Approvals',
      icon: Icons.verified_user_rounded,
      isBuilt: false,
      description: 'Review and approve operational sign-offs',
    ),
    ModuleItem(
      key: 'transport',
      title: 'Transport',
      icon: Icons.directions_bus_rounded,
      isBuilt: false,
      description: 'Monitor logistics, fleet & shuttle routes',
    ),
    ModuleItem(
      key: 'inventory',
      title: 'Inventory',
      icon: Icons.inventory_2_rounded,
      isBuilt: false,
      description: 'Track raw materials, warehouse stock & goods',
    ),
    ModuleItem(
      key: 'sales',
      title: 'Sales',
      icon: Icons.point_of_sale_rounded,
      isBuilt: false,
      description: 'Manage sales orders, leads & customer relations',
    ),
    ModuleItem(
      key: 'reports',
      title: 'Reports',
      icon: Icons.analytics_rounded,
      isBuilt: false,
      description: 'Executive analytics, operational KPI & factory reports',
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
  AppRole.employee: [
    ModuleItem.findByKey('attendance'),
    ModuleItem.findByKey('leave'),
  ],
  AppRole.manager: [
    ModuleItem.findByKey('attendance'),
    ModuleItem.findByKey('leave'),
    ModuleItem.findByKey('approvals'),
    ModuleItem.findByKey('reports'),
  ],
  AppRole.hr_officer: [
    ModuleItem.findByKey('attendance'),
    ModuleItem.findByKey('leave'),
    ModuleItem.findByKey('approvals'),
    ModuleItem.findByKey('reports'),
  ],
  AppRole.warehouse_officer: [
    ModuleItem.findByKey('attendance'),
    ModuleItem.findByKey('leave'),
    ModuleItem.findByKey('inventory'),
  ],
  AppRole.sales_officer: [
    ModuleItem.findByKey('attendance'),
    ModuleItem.findByKey('leave'),
    ModuleItem.findByKey('sales'),
  ],
  AppRole.transporter: [
    ModuleItem.findByKey('attendance'),
    ModuleItem.findByKey('leave'),
    ModuleItem.findByKey('transport'),
  ],
  AppRole.admin: [
    ModuleItem.findByKey('attendance'),
    ModuleItem.findByKey('leave'),
    ModuleItem.findByKey('approvals'),
    ModuleItem.findByKey('transport'),
    ModuleItem.findByKey('inventory'),
    ModuleItem.findByKey('sales'),
    ModuleItem.findByKey('reports'),
  ],
};
