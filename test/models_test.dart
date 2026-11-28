import 'package:flutter_test/flutter_test.dart';
import 'package:factoryone/core/constants/app_roles.dart';
import 'package:factoryone/features/auth/models/user.dart';
import 'package:factoryone/features/availability/models/stock_availability.dart';
import 'package:factoryone/features/collections/models/customer_ledger_item.dart';
import 'package:factoryone/features/customers/models/customer.dart';
import 'package:factoryone/features/orders/models/payment.dart';
import 'package:factoryone/features/orders/models/sales_order.dart';
import 'package:factoryone/features/products/models/product.dart';
import 'package:factoryone/features/stock/models/stock_item.dart';
import 'package:factoryone/features/stock/models/stock_movement.dart';

void main() {
  group('Models JSON Deserialization Tests', () {
    test('User.fromJson parses role and department_id/manager_id successfully', () {
      final json = {
        'id': 5,
        'name': 'Demo Sales Officer',
        'email': 'sales@factoryone.com',
        'role': 'sales_officer',
        'department_id': 2,
        'manager_id': null,
      };
      final user = User.fromJson(json);
      expect(user.id, '5');
      expect(user.role, AppRole.sales_officer);
      expect(user.departmentId, '2');
      expect(user.managerId, isNull);
      expect(user.toJson()['role'], 'sales_officer');
    });

    test('User.fromJson throws FormatException for unknown or missing role', () {
      expect(
        () => User.fromJson({'id': '1', 'name': 'T', 'email': 't@f.com', 'role': 'unknown'}),
        throwsA(isA<FormatException>()),
      );
      expect(
        () => User.fromJson({'id': '1', 'name': 'T', 'email': 't@f.com'}),
        throwsA(isA<FormatException>()),
      );
    });

    test('DemoAccount.fromJson throws FormatException for unknown role', () {
      expect(
        () => DemoAccount.fromJson({'email': 'd@f.com', 'role': 'bad_role'}),
        throwsA(isA<FormatException>()),
      );
    });

    test('Product.fromJson parses unit_price and reorder_level as string decimals', () {
      final json = {
        'id': 2,
        'sku': 'TMT-12',
        'name': 'TMT Bar 12mm',
        'unit': 'tonne',
        'unit_price': '95000.00',
        'reorder_level': '20.000',
        'is_active': true,
      };
      final prod = Product.fromJson(json);
      expect(prod.id, 2);
      expect(prod.unitPrice, '95000.00');
      expect(prod.reorderLevel, '20.000');
      expect(prod.toJson()['unit_price'], '95000.00');
    });

    test('Customer.fromJson preserves string decimals and toJson works', () {
      final json = {
        'id': 7,
        'name': 'Customer A',
        'credit_limit': '10000000.00',
        'total_ordered': '190000.00',
        'total_paid': '50000.00',
        'outstanding': '140000.00',
      };
      final cust = Customer.fromJson(json);
      expect(cust.creditLimit, '10000000.00');
      expect(cust.totalOrdered, '190000.00');
      expect(cust.outstanding, '140000.00');
      expect(cust.toJson()['credit_limit'], '10000000.00');
    });

    test('StockItem.fromJson preserves string decimals', () {
      final json = {
        'warehouse_id': 1,
        'warehouse_name': 'Main',
        'product_id': 2,
        'sku': 'TMT-12',
        'product_name': 'TMT Bar 12mm',
        'unit': 'tonne',
        'quantity': '240.000',
        'reorder_level': '20.000',
        'low_stock': false,
      };
      final item = StockItem.fromJson(json);
      expect(item.quantity, '240.000');
      expect(item.reorderLevel, '20.000');
      expect(item.toJson()['quantity'], '240.000');
    });

    test('StockMovement.fromJson handles string id (BIGSERIAL) and decimal quantities', () {
      final json = {
        'id': '9876543210',
        'warehouse_id': 1,
        'product_id': 2,
        'movement_type': 'stock_in',
        'quantity_change': '240.000',
        'balance_after': '240.000',
      };
      final mov = StockMovement.fromJson(json);
      expect(mov.id, '9876543210');
      expect(mov.quantityChange, '240.000');
      expect(mov.toJson()['id'], '9876543210');
    });

    test('SalesOrder.fromJson parses items and payments preserving string decimals', () {
      final json = {
        'id': 1,
        'order_no': 'SO-000001',
        'customer_id': 7,
        'warehouse_id': 1,
        'status': 'confirmed',
        'total_amount': '190000.00',
        'created_by': 5,
        'created_at': '2026-11-28T05:30:48.123Z',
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
          }
        ],
        'payments': [
          {
            'id': 1,
            'order_id': 1,
            'customer_id': 7,
            'amount': '50000.00',
            'method': 'bank',
          }
        ]
      };
      final order = SalesOrder.fromJson(json);
      expect(order.totalAmount, '190000.00');
      expect(order.paidAmount, '50000.00');
      expect(order.outstandingAmount, '140000.00');
      expect(order.items?.first.lineTotal, '190000.00');
      expect(order.payments?.first.amount, '50000.00');
      expect(order.toJson()['total_amount'], '190000.00');
    });

    test('CustomerLedgerItem.fromJson parses correctly', () {
      final json = {
        'occurred_at': '2026-11-28T05:30:51.370Z',
        'event_type': 'payment',
        'event_id': 1,
        'amount': '50000.00',
        'balance': '140000.00',
      };
      final item = CustomerLedgerItem.fromJson(json);
      expect(item.eventType, 'payment');
      expect(item.amount, '50000.00');
      expect(item.balance, '140000.00');
      expect(item.toJson()['amount'], '50000.00');
    });

    test('StockAvailability.fromJson parses correctly', () {
      final json = {
        'warehouse_id': 2,
        'warehouse_name': 'Depot',
        'product_id': 1,
        'sku': 'TMT-10',
        'product_name': 'TMT Bar',
        'unit': 'tonne',
        'unit_price': '92000.00',
        'available_quantity': '12.000',
        'availability_status': 'low',
      };
      final avail = StockAvailability.fromJson(json);
      expect(avail.availableQuantity, '12.000');
      expect(avail.availabilityStatus, 'low');
      expect(avail.toJson()['available_quantity'], '12.000');
    });

    test('Payment.fromJson parses paid_amount and outstanding_amount correctly', () {
      final json = {
        'id': 1,
        'order_id': 1,
        'customer_id': 7,
        'amount': '50000.00',
        'method': 'bank',
        'paid_amount': '50000.00',
        'outstanding_amount': '140000.00',
      };
      final payment = Payment.fromJson(json);
      expect(payment.paidAmount, '50000.00');
      expect(payment.outstandingAmount, '140000.00');
    });
  });
}
