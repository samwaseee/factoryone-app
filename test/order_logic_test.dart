import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:factoryone/core/constants/app_roles.dart';
import 'package:factoryone/core/widgets/money_text.dart';
import 'package:factoryone/features/availability/models/stock_availability.dart';
import 'package:factoryone/features/orders/controllers/create_order_controller.dart';
import 'package:factoryone/features/stock/models/stock_movement.dart';

void main() {
  group('Order & Stock Logic Tests', () {
    test('DraftOrderItem shortage logic with decimal precision', () {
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

      final item1 = DraftOrderItem(availability: avail, quantity: '20.000');
      expect(item1.isShort, isTrue);

      final item2 = DraftOrderItem(availability: avail, quantity: '12.000');
      expect(item2.isShort, isFalse);

      final item3 = DraftOrderItem(availability: avail, quantity: '12.0001');
      expect(item3.isShort, isTrue);

      final item4 = DraftOrderItem(availability: avail, quantity: 'invalid');
      expect(item4.isShort, isFalse);
    });

    test('Stock movement sign rule (startsWith minus)', () {
      final posMov = StockMovement.fromJson({
        'id': '1',
        'warehouse_id': 1,
        'product_id': 2,
        'movement_type': 'stock_in',
        'quantity_change': '240.000',
        'balance_after': '240.000',
      });
      expect(posMov.quantityChange.startsWith('-'), isFalse);

      final negMov = StockMovement.fromJson({
        'id': '2',
        'warehouse_id': 1,
        'product_id': 2,
        'movement_type': 'order_allocation',
        'quantity_change': '-10.000',
        'balance_after': '230.000',
      });
      expect(negMov.quantityChange.startsWith('-'), isTrue);
    });

    test('Decimal comparison helper test', () {
      final d1 = Decimal.parse('12.345');
      final d2 = Decimal.parse('12.345000');
      final d3 = Decimal.parse('12.346');
      final d4 = Decimal.parse('10.000');

      expect(d1 == d2, isTrue);
      expect(d3 > d1, isTrue);
      expect(d4 < d1, isTrue);
    });

    test('formatMoneyString formats decimal strings into BDT currency', () {
      expect(formatMoneyString('95000.00'), '৳ 95,000.00');
      expect(formatMoneyString('10000000.00'), '৳ 10,000,000.00');
      expect(formatMoneyString('0.00'), '৳ 0.00');
      expect(formatMoneyString(''), '৳ 0.00');
    });

    test('price and quantity regex helper validation tests', () {
      final priceRegex = RegExp(r'^\d+(\.\d{1,2})?$');
      final quantityRegex = RegExp(r'^\d+(\.\d{1,3})?$');

      bool isValidPrice(String val) {
        if (!priceRegex.hasMatch(val)) return false;
        try {
          return Decimal.parse(val) > Decimal.zero;
        } catch (_) {
          return false;
        }
      }

      bool isValidQuantity(String val) {
        if (!quantityRegex.hasMatch(val)) return false;
        try {
          return Decimal.parse(val) >= Decimal.zero;
        } catch (_) {
          return false;
        }
      }

      expect(isValidPrice('95000.00'), isTrue);
      expect(isValidPrice('0'), isFalse);
      expect(isValidPrice('0.00'), isFalse);
      expect(isValidPrice('1.234'), isFalse);
      expect(isValidPrice('abc'), isFalse);

      expect(isValidQuantity('2.000'), isTrue);
      expect(isValidQuantity('0'), isTrue);
      expect(isValidQuantity('0.000'), isTrue);
      expect(isValidQuantity('1.0001'), isFalse);
      expect(isValidQuantity('abc'), isFalse);
    });

    test('role-based visibility rule for product add/edit controls', () {
      bool canManageProducts(AppRole role) {
        return role == AppRole.warehouse_officer || role == AppRole.admin;
      }

      expect(canManageProducts(AppRole.warehouse_officer), isTrue);
      expect(canManageProducts(AppRole.admin), isTrue);
      expect(canManageProducts(AppRole.manager), isFalse);
      expect(canManageProducts(AppRole.sales_officer), isFalse);
      expect(canManageProducts(AppRole.employee), isFalse);
    });
  });
}
