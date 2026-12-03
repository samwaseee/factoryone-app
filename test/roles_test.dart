// ignore: deprecated_member_use
import 'package:flutter_test/flutter_test.dart';
import 'package:factoryone/core/constants/app_roles.dart';
import 'package:factoryone/core/constants/role_modules.dart';

void main() {
  group('AppRole & Role Modules Tests', () {
    test('AppRole.fromBackend maps employee correctly', () {
      expect(AppRole.fromBackend('employee'), AppRole.employee);
      expect(AppRole.fromBackend('EMPLOYEE'), AppRole.employee);
    });
    test('AppRole.fromBackend maps manager correctly', () {
      expect(AppRole.fromBackend('manager'), AppRole.manager);
      expect(AppRole.fromBackend('MANAGER'), AppRole.manager);
    });
    test('AppRole.fromBackend maps hr_officer correctly', () {
      expect(AppRole.fromBackend('hr_officer'), AppRole.hr_officer);
    });
    test('AppRole.fromBackend maps warehouse_officer correctly', () {
      expect(AppRole.fromBackend('warehouse_officer'), AppRole.warehouse_officer);
    });
    test('AppRole.fromBackend maps sales_officer correctly', () {
      expect(AppRole.fromBackend('sales_officer'), AppRole.sales_officer);
    });
    test('AppRole.fromBackend maps transporter correctly', () {
      expect(AppRole.fromBackend('transporter'), AppRole.transporter);
    });
    test('AppRole.fromBackend maps admin correctly', () {
      expect(AppRole.fromBackend('admin'), AppRole.admin);
    });

    test('AppRole.fromBackend returns null for unknown, null, or empty', () {
      expect(AppRole.fromBackend('unknown'), isNull);
      expect(AppRole.fromBackend(''), isNull);
      expect(AppRole.fromBackend(null), isNull);
    });

    test('roleModules map contains all 7 roles and correct access', () {
      for (final role in AppRole.values) {
        expect(roleModules.containsKey(role), isTrue);
      }

      expect(roleModules[AppRole.sales_officer]!.map((m) => m.key), equals(['customers', 'orders', 'collections', 'availability', 'leave']));
      expect(roleModules[AppRole.warehouse_officer]!.map((m) => m.key), equals(['stock', 'products', 'transfers', 'leave']));
      expect(roleModules[AppRole.manager]!.map((m) => m.key), equals(['customers', 'orders', 'collections', 'stock', 'products', 'transfers', 'approvals', 'leave']));
      expect(roleModules[AppRole.admin]!.map((m) => m.key), equals(['customers', 'orders', 'collections', 'stock', 'products', 'transfers', 'approvals', 'users', 'audit']));
      expect(roleModules[AppRole.employee]!.map((m) => m.key), equals(['leave']));
      expect(roleModules[AppRole.hr_officer]!.map((m) => m.key), equals(['approvals', 'leave']));
      expect(roleModules[AppRole.transporter], isEmpty);
    });
  });
}
