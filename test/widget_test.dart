import 'package:decimal/decimal.dart';
import 'package:dio/dio.dart';
import 'package:factoryone/core/api/api_exception.dart';
import 'package:factoryone/core/constants/app_roles.dart';
import 'package:factoryone/core/constants/role_modules.dart';
import 'package:factoryone/core/theme/app_theme.dart';
import 'package:factoryone/core/widgets/money_text.dart';
import 'package:factoryone/core/widgets/status_chip.dart';
import 'package:factoryone/features/availability/models/stock_availability.dart';
import 'package:factoryone/features/orders/controllers/create_order_controller.dart';
import 'package:factoryone/features/orders/models/payment.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ApiException fromDioException tests', () {
    test('maps DioException with 409 response envelope correctly', () {
      final dioEx = DioException(
        requestOptions: RequestOptions(path: '/sales-orders/1/confirm'),
        response: Response(
          requestOptions: RequestOptions(path: '/sales-orders/1/confirm'),
          statusCode: 409,
          data: {
            'success': false,
            'data': {
              'shortages': [
                {'product_id': 1, 'product_name': 'TMT Bar 10mm', 'requested': '20.000', 'available': '12.000'}
              ]
            },
            'message': 'Insufficient stock for sales order'
          },
        ),
      );

      final apiEx = ApiException.fromDioException(dioEx);
      expect(apiEx.statusCode, 409);
      expect(apiEx.message, 'Insufficient stock for sales order');
      expect(apiEx.data, isNotNull);
      final shortages = (apiEx.data as Map<String, dynamic>)['shortages'] as List;
      expect(shortages.length, 1);
      expect(shortages.first['requested'], '20.000');
    });

    test('maps DioException with no response to connection error message', () {
      final dioEx = DioException(
        requestOptions: RequestOptions(path: '/test'),
        message: 'Connection failed',
      );

      final apiEx = ApiException.fromDioException(dioEx);
      expect(apiEx.statusCode, isNull);
      expect(apiEx.message, 'Connection failed');
    });
  });

  group('DraftOrderItem shortage logic tests', () {
    test('compares requested vs available quantities accurately using decimal', () {
      const avail = StockAvailability(
        warehouseId: 1,
        warehouseName: 'Main',
        productId: 1,
        sku: 'TMT-10',
        productName: 'TMT Bar',
        unit: 'tonne',
        unitPrice: '95000.00',
        availableQuantity: '12.000',
        availabilityStatus: 'in_stock',
      );

      // 1. "20.000" requested vs "12.000" available is short
      final item1 = DraftOrderItem(availability: avail, quantity: '20.000');
      expect(item1.isShort, isTrue);

      // 2. "12.000" requested vs "12.000" available is not short
      final item2 = DraftOrderItem(availability: avail, quantity: '12.000');
      expect(item2.isShort, isFalse);

      // 3. "12.0001" requested vs "12.000" available is short
      final item3 = DraftOrderItem(availability: avail, quantity: '12.0001');
      expect(item3.isShort, isTrue);

      // 4. Invalid input does not crash
      final item4 = DraftOrderItem(availability: avail, quantity: 'invalid');
      expect(item4.isShort, isFalse);
    });
  });

  group('Payment JSON deserialization tests', () {
    test('Payment.fromJson parses paid_amount and outstanding_amount correctly', () {
      final json = {
        'id': 1,
        'order_id': 1,
        'customer_id': 7,
        'amount': '50000.00',
        'method': 'bank',
        'reference': 'DOC-RECEIPT-01',
        'paid_amount': '50000.00',
        'outstanding_amount': '140000.00',
      };

      final payment = Payment.fromJson(json);
      expect(payment.id, 1);
      expect(payment.amount, '50000.00');
      expect(payment.paidAmount, '50000.00');
      expect(payment.outstandingAmount, '140000.00');
    });
  });

  group('StatusChip widget tests', () {
    testWidgets('StatusChip renders correct labels for availability statuses', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                StatusChip(status: 'in_stock'),
                StatusChip(status: 'low'),
                StatusChip(status: 'out_of_stock'),
              ],
            ),
          ),
        ),
      );

      expect(find.text('In stock'), findsOneWidget);
      expect(find.text('Low stock'), findsOneWidget);
      expect(find.text('Out of stock'), findsOneWidget);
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
