import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:factoryone/core/widgets/money_text.dart';
import 'package:factoryone/features/availability/models/stock_availability.dart';
import 'package:factoryone/features/orders/controllers/create_order_controller.dart';
import 'package:factoryone/features/orders/controllers/order_detail_controller.dart';
import 'package:factoryone/features/orders/models/order_payment_payload.dart';
import 'package:factoryone/features/stock/models/stock_movement.dart';

void main() {
  group('Order & Stock Logic Tests', () {
    test('OrderDetailController.isItemShort compares quantities with Decimal precision', () {
      final controller = OrderDetailController();
      controller.lineAvailability[1] = const StockAvailability(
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

      // Equal values: 12.000 requested vs 12.000 available -> not short
      expect(controller.isItemShort(1, '12.000'), isFalse);

      // Slightly over available: 12.0001 requested vs 12.000 available -> short
      expect(controller.isItemShort(1, '12.0001'), isTrue);

      // Less than available: 11.9999 requested vs 12.000 available -> not short
      expect(controller.isItemShort(1, '11.9999'), isFalse);
    });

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

    test('buildConfirmPayload tests importing real function', () {
      final payload = buildConfirmPayload(
        collectPayment: true,
        amount: '50000.00',
        method: 'bank',
        reference: 'REF-1',
      );
      expect(payload, isNotNull);
      expect(payload!['initial_payment']['amount'], '50000.00');
      expect(payload['initial_payment']['method'], 'bank');
      expect(payload['initial_payment']['reference'], 'REF-1');

      final nullPayload = buildConfirmPayload(
        collectPayment: false,
        amount: '50000.00',
        method: 'cash',
      );
      expect(nullPayload, isNull);

      final noRefPayload = buildConfirmPayload(
        collectPayment: true,
        amount: '12345.67',
        method: 'cash',
        reference: '   ',
      );
      expect(noRefPayload!['initial_payment'].containsKey('reference'), isFalse);
    });
  });
}
