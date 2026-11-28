import 'package:factoryone/core/constants/app_roles.dart';
import 'package:factoryone/core/constants/role_modules.dart';
import 'package:factoryone/core/theme/app_theme.dart';
import 'package:factoryone/core/widgets/money_text.dart';
import 'package:factoryone/features/auth/models/user.dart';
import 'package:factoryone/features/customers/models/customer.dart';
import 'package:factoryone/features/stock/models/stock_item.dart';
import 'package:factoryone/features/stock/models/stock_movement.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppRole parsing tests', () {
    test('backend role strings map to AppRole for all 7 roles', () {
      expect(AppRole.fromBackend('employee'), AppRole.employee);
      expect(AppRole.fromBackend('MANAGER'), AppRole.manager);
      expect(AppRole.fromBackend('hr_officer'), AppRole.hr_officer);
      expect(AppRole.fromBackend(' Warehouse_Officer '), AppRole.warehouse_officer);
      expect(AppRole.fromBackend('SALES_OFFICER'), AppRole.sales_officer);
      expect(AppRole.fromBackend('transporter'), AppRole.transporter);
      expect(AppRole.fromBackend('admin'), AppRole.admin);
    });

    test('unknown or null backend values return null', () {
      expect(AppRole.fromBackend('unknown'), isNull);
      expect(AppRole.fromBackend(''), isNull);
      expect(AppRole.fromBackend(null), isNull);
    });
  });

  group('Model JSON Deserialization tests with string decimals', () {
    test('User.fromJson parses roles and department/manager IDs', () {
      final json = {
        'id': 5,
        'name': 'Demo Sales Officer',
        'email': 'sales_officer@factoryone.com',
        'role': 'sales_officer',
        'department_id': 2,
        'manager_id': null,
      };
      final user = User.fromJson(json);
      expect(user.id, '5');
      expect(user.role, AppRole.sales_officer);
      expect(user.departmentId, '2');
      expect(user.managerId, isNull);
    });

    test('Customer.fromJson preserves numeric decimal strings', () {
      final json = {
        'id': 7,
        'name': 'API Example Customer',
        'phone': '+8801711112233',
        'address': 'Agrabad, Chattogram',
        'credit_limit': '10000000.00',
        'is_active': true,
        'total_ordered': '190000.00',
        'total_paid': '50000.00',
        'outstanding': '140000.00',
      };
      final customer = Customer.fromJson(json);
      expect(customer.id, 7);
      expect(customer.creditLimit, '10000000.00');
      expect(customer.totalOrdered, '190000.00');
      expect(customer.totalPaid, '50000.00');
      expect(customer.outstanding, '140000.00');
    });

    test('StockItem.fromJson preserves decimal strings and low_stock flag', () {
      final json = {
        'warehouse_id': 1,
        'warehouse_name': 'Chattogram Main Warehouse',
        'product_id': 2,
        'sku': 'TMT-12',
        'product_name': 'TMT Bar 12mm',
        'unit': 'tonne',
        'quantity': '240.000',
        'reorder_level': '20.000',
        'low_stock': false,
      };
      final item = StockItem.fromJson(json);
      expect(item.warehouseId, 1);
      expect(item.quantity, '240.000');
      expect(item.reorderLevel, '20.000');
      expect(item.lowStock, isFalse);
    });

    test('StockMovement.fromJson handles string ID and decimal quantities', () {
      final json = {
        'id': '11',
        'warehouse_id': 1,
        'product_id': 2,
        'movement_type': 'stock_in',
        'quantity_change': '1.125',
        'balance_after': '241.125',
        'note': 'API documentation example receipt',
      };
      final movement = StockMovement.fromJson(json);
      expect(movement.id, '11');
      expect(movement.quantityChange, '1.125');
      expect(movement.balanceAfter, '241.125');
    });
  });

  group('Money formatting tests', () {
    test('formatMoneyString formats decimal strings into BDT currency', () {
      expect(formatMoneyString('95000.00'), '৳ 95,000.00');
      expect(formatMoneyString('10000000.00'), '৳ 10,000,000.00');
      expect(formatMoneyString('0.00'), '৳ 0.00');
      expect(formatMoneyString(''), '৳ 0.00');
    });
  });

  group('roleModules map tests for Sales & Inventory App', () {
    test('roleModules contains map for all 7 roles', () {
      for (final role in AppRole.values) {
        expect(roleModules.containsKey(role), isTrue);
      }
    });

    test('sales_officer gets customers, orders, collections', () {
      final modules = roleModules[AppRole.sales_officer]!.map((m) => m.key).toList();
      expect(modules, equals(['customers', 'orders', 'collections']));
    });

    test('warehouse_officer gets stock, products', () {
      final modules = roleModules[AppRole.warehouse_officer]!.map((m) => m.key).toList();
      expect(modules, equals(['stock', 'products']));
    });

    test('manager gets all 5 modules', () {
      final modules = roleModules[AppRole.manager]!.map((m) => m.key).toList();
      expect(
        modules,
        equals(['customers', 'orders', 'collections', 'stock', 'products']),
      );
    });

    test('admin gets all 5 modules', () {
      final modules = roleModules[AppRole.admin]!.map((m) => m.key).toList();
      expect(
        modules,
        equals(['customers', 'orders', 'collections', 'stock', 'products']),
      );
    });

    test('employee, hr_officer, transporter get stock only', () {
      for (final role in [AppRole.employee, AppRole.hr_officer, AppRole.transporter]) {
        final modules = roleModules[role]!.map((m) => m.key).toList();
        expect(modules, equals(['stock']), reason: 'Role $role failed');
      }
    });
  });

  test('light theme uses Material 3', () {
    expect(AppTheme.light.useMaterial3, isTrue);
  });
}
