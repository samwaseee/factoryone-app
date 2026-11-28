import 'package:decimal/decimal.dart';
import 'package:factoryone/core/api/api_exception.dart';
import 'package:factoryone/core/constants/app_roles.dart';
import 'package:factoryone/core/constants/role_modules.dart';
import 'package:factoryone/core/theme/app_theme.dart';
import 'package:factoryone/core/widgets/money_text.dart';
import 'package:factoryone/features/auth/models/user.dart';
import 'package:factoryone/features/availability/models/stock_availability.dart';
import 'package:factoryone/features/collections/models/customer_ledger_item.dart';
import 'package:factoryone/features/customers/models/customer.dart';
import 'package:factoryone/features/orders/models/sales_order.dart';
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

    test('StockAvailability.fromJson parses decimal strings and availability status', () {
      final json = {
        'warehouse_id': 2,
        'warehouse_name': 'Dhaka Depot',
        'product_id': 1,
        'sku': 'TMT-10',
        'product_name': 'TMT Bar 10mm',
        'unit': 'tonne',
        'unit_price': '92000.00',
        'available_quantity': '12.000',
        'availability_status': 'low',
      };
      final avail = StockAvailability.fromJson(json);
      expect(avail.warehouseId, 2);
      expect(avail.productId, 1);
      expect(avail.unitPrice, '92000.00');
      expect(avail.availableQuantity, '12.000');
      expect(avail.availabilityStatus, 'low');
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

    test('SalesOrder with items and payments parses decimal strings correctly', () {
      final json = {
        'id': 1,
        'order_no': 'SO-000001',
        'customer_id': 7,
        'warehouse_id': 1,
        'status': 'confirmed',
        'total_amount': '190000.00',
        'note': 'API documentation example order',
        'created_by': 5,
        'created_at': '2026-11-28T05:30:48.123Z',
        'confirmed_at': '2026-11-28T05:30:48.821Z',
        'cancelled_at': null,
        'customer_name': 'API Example Customer',
        'warehouse_name': 'Chattogram Main Warehouse',
        'paid_amount': '50000.00',
        'outstanding_amount': '140000.00',
        'items': [
          {
            'id': 1,
            'order_id': 1,
            'product_id': 2,
            'quantity': '2.000',
            'unit_price': '95000.00',
            'line_total': '190000.00',
            'sku': 'TMT-12',
            'product_name': 'TMT Bar 12mm',
            'unit': 'tonne'
          }
        ],
        'payments': [
          {
            'id': 1,
            'order_id': 1,
            'customer_id': 7,
            'amount': '50000.00',
            'method': 'bank',
            'reference': 'DOC-RECEIPT-01',
            'received_at': '2026-11-28T05:30:51.370Z',
            'received_by': 5
          }
        ]
      };

      final order = SalesOrder.fromJson(json);
      expect(order.id, 1);
      expect(order.orderNo, 'SO-000001');
      expect(order.totalAmount, '190000.00');
      expect(order.paidAmount, '50000.00');
      expect(order.outstandingAmount, '140000.00');
      expect(order.items?.length, 1);
      expect(order.items?.first.quantity, '2.000');
      expect(order.items?.first.unitPrice, '95000.00');
      expect(order.items?.first.lineTotal, '190000.00');
      expect(order.payments?.length, 1);
      expect(order.payments?.first.amount, '50000.00');
      expect(order.payments?.first.method, 'bank');
    });

    test('CustomerLedgerItem parses event type, amount and balance', () {
      final json = {
        'occurred_at': '2026-11-28T05:30:51.370Z',
        'event_type': 'payment',
        'event_id': 1,
        'reference': 'DOC-RECEIPT-01',
        'amount': '50000.00',
        'balance': '140000.00'
      };

      final ledgerItem = CustomerLedgerItem.fromJson(json);
      expect(ledgerItem.eventType, 'payment');
      expect(ledgerItem.amount, '50000.00');
      expect(ledgerItem.balance, '140000.00');
    });
  });

  group('Decimal comparison helper tests', () {
    test('Decimal package handles equal, greater, less and many decimals correctly', () {
      final d1 = Decimal.parse('12.345');
      final d2 = Decimal.parse('12.345000');
      final d3 = Decimal.parse('12.346');
      final d4 = Decimal.parse('10.000');

      expect(d1 == d2, isTrue);
      expect(d3 > d1, isTrue);
      expect(d4 < d1, isTrue);
    });
  });

  group('ApiException 409 conflict mapping tests', () {
    test('ApiException mapping extracts statusCode, message and data', () {
      final error = ApiException(
        statusCode: 409,
        message: 'Insufficient stock for sales order',
        data: {
          'shortages': [
            {'product_id': 1, 'product_name': 'TMT Bar 10mm', 'requested': '20.000', 'available': '12.000'}
          ]
        },
      );

      final mapped = ApiException.fromDioException(error);
      expect(mapped.statusCode, 409);
      expect(mapped.message, 'Insufficient stock for sales order');
      expect(mapped.data, isNotNull);
      final shortages = (mapped.data as Map<String, dynamic>)['shortages'] as List;
      expect(shortages.length, 1);
      expect(shortages.first['requested'], '20.000');
    });
  });

  group('Stock movement sign rule tests', () {
    test('quantity change starting without minus is an increase', () {
      final posMovement = StockMovement.fromJson({
        'id': '1',
        'warehouse_id': 1,
        'product_id': 2,
        'movement_type': 'stock_in',
        'quantity_change': '240.000',
        'balance_after': '240.000',
      });
      expect(posMovement.quantityChange.startsWith('-'), isFalse);

      final negMovement = StockMovement.fromJson({
        'id': '2',
        'warehouse_id': 1,
        'product_id': 2,
        'movement_type': 'order_allocation',
        'quantity_change': '-10.000',
        'balance_after': '230.000',
      });
      expect(negMovement.quantityChange.startsWith('-'), isTrue);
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

    test('sales_officer gets customers, orders, collections, availability', () {
      final modules = roleModules[AppRole.sales_officer]!.map((m) => m.key).toList();
      expect(modules, equals(['customers', 'orders', 'collections', 'availability']));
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

    test('employee, hr_officer, transporter get empty list []', () {
      for (final role in [AppRole.employee, AppRole.hr_officer, AppRole.transporter]) {
        final modules = roleModules[role]!.map((m) => m.key).toList();
        expect(modules, isEmpty, reason: 'Role $role should have no modules assigned');
      }
    });
  });

  test('light theme uses Material 3', () {
    expect(AppTheme.light.useMaterial3, isTrue);
  });
}
