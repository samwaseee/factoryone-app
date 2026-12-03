import 'package:flutter_test/flutter_test.dart';
import 'package:factoryone/core/constants/app_roles.dart';
import 'package:factoryone/core/constants/permissions.dart';

void main() {
  group('Permissions Utility Tests across all 7 roles', () {
    test('canManageProducts permission', () {
      expect(Permissions.canManageProducts(AppRole.warehouse_officer), isTrue);
      expect(Permissions.canManageProducts(AppRole.admin), isTrue);
      expect(Permissions.canManageProducts(AppRole.manager), isFalse);
      expect(Permissions.canManageProducts(AppRole.sales_officer), isFalse);
      expect(Permissions.canManageProducts(AppRole.employee), isFalse);
      expect(Permissions.canManageProducts(AppRole.hr_officer), isFalse);
      expect(Permissions.canManageProducts(AppRole.transporter), isFalse);
    });

    test('canReceiveStock permission', () {
      expect(Permissions.canReceiveStock(AppRole.warehouse_officer), isTrue);
      expect(Permissions.canReceiveStock(AppRole.admin), isFalse);
      expect(Permissions.canReceiveStock(AppRole.manager), isFalse);
      expect(Permissions.canReceiveStock(AppRole.sales_officer), isFalse);
      expect(Permissions.canReceiveStock(AppRole.employee), isFalse);
      expect(Permissions.canReceiveStock(AppRole.hr_officer), isFalse);
      expect(Permissions.canReceiveStock(AppRole.transporter), isFalse);
    });

    test('canManageCustomers permission', () {
      expect(Permissions.canManageCustomers(AppRole.sales_officer), isTrue);
      expect(Permissions.canManageCustomers(AppRole.manager), isTrue);
      expect(Permissions.canManageCustomers(AppRole.admin), isFalse);
      expect(Permissions.canManageCustomers(AppRole.warehouse_officer), isFalse);
      expect(Permissions.canManageCustomers(AppRole.employee), isFalse);
      expect(Permissions.canManageCustomers(AppRole.hr_officer), isFalse);
      expect(Permissions.canManageCustomers(AppRole.transporter), isFalse);
    });

    test('canCreateOrders permission', () {
      expect(Permissions.canCreateOrders(AppRole.sales_officer), isTrue);
      expect(Permissions.canCreateOrders(AppRole.manager), isTrue);
      expect(Permissions.canCreateOrders(AppRole.admin), isFalse);
      expect(Permissions.canCreateOrders(AppRole.warehouse_officer), isFalse);
      expect(Permissions.canCreateOrders(AppRole.employee), isFalse);
      expect(Permissions.canCreateOrders(AppRole.hr_officer), isFalse);
      expect(Permissions.canCreateOrders(AppRole.transporter), isFalse);
    });

    test('canRecordPayments permission', () {
      expect(Permissions.canRecordPayments(AppRole.sales_officer), isTrue);
      expect(Permissions.canRecordPayments(AppRole.manager), isTrue);
      expect(Permissions.canRecordPayments(AppRole.admin), isFalse);
      expect(Permissions.canRecordPayments(AppRole.warehouse_officer), isFalse);
      expect(Permissions.canRecordPayments(AppRole.employee), isFalse);
      expect(Permissions.canRecordPayments(AppRole.hr_officer), isFalse);
      expect(Permissions.canRecordPayments(AppRole.transporter), isFalse);
    });

    test('canAdjustStock permission', () {
      expect(Permissions.canAdjustStock(AppRole.warehouse_officer), isTrue);
      expect(Permissions.canAdjustStock(AppRole.admin), isFalse);
      expect(Permissions.canAdjustStock(AppRole.manager), isFalse);
      expect(Permissions.canAdjustStock(AppRole.sales_officer), isFalse);
      expect(Permissions.canAdjustStock(AppRole.employee), isFalse);
      expect(Permissions.canAdjustStock(AppRole.hr_officer), isFalse);
      expect(Permissions.canAdjustStock(AppRole.transporter), isFalse);
    });
  });
}
