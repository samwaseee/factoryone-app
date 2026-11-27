// ignore_for_file: constant_identifier_names
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

enum AppRole {
  employee('employee', 'Employee'),
  manager('manager', 'Manager'),
  hr_officer('hr_officer', 'HR Officer'),
  warehouse_officer('warehouse_officer', 'Warehouse Officer'),
  sales_officer('sales_officer', 'Sales Officer'),
  transporter('transporter', 'Transporter'),
  admin('admin', 'Admin');

  const AppRole(this.backendValue, this.displayName);

  final String backendValue;
  final String displayName;

  static AppRole? fromBackend(String? value) {
    if (value == null) return null;
    final normalized = value.trim().toLowerCase();
    for (final role in values) {
      if (role.backendValue == normalized) return role;
    }
    return null;
  }
}

extension AppRoleUI on AppRole {
  Color get color {
    switch (this) {
      case AppRole.admin:
        return Colors.deepPurple;
      case AppRole.manager:
        return Colors.blue;
      case AppRole.hr_officer:
        return Colors.purple;
      case AppRole.warehouse_officer:
        return Colors.orange;
      case AppRole.sales_officer:
        return Colors.indigo;
      case AppRole.transporter:
        return Colors.teal;
      case AppRole.employee:
        return Colors.green;
    }
  }
}
