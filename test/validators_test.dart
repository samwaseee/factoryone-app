import 'package:flutter_test/flutter_test.dart';
import 'package:factoryone/core/utils/validators.dart';

void main() {
  group('Validators Utility Tests', () {
    test('isValidPrice validation', () {
      expect(Validators.isValidPrice('95000.00'), isTrue);
      expect(Validators.isValidPrice('12.5'), isTrue);
      expect(Validators.isValidPrice('0'), isFalse);
      expect(Validators.isValidPrice('0.00'), isFalse);
      expect(Validators.isValidPrice('1.234'), isFalse);
      expect(Validators.isValidPrice('abc'), isFalse);
      expect(Validators.isValidPrice(''), isFalse);
      expect(Validators.isValidPrice(null), isFalse);
    });

    test('isValidQuantity & isPositiveQuantity validation', () {
      expect(Validators.isValidQuantity('2.000'), isTrue);
      expect(Validators.isValidQuantity('0'), isTrue);
      expect(Validators.isValidQuantity('0.000'), isTrue);
      expect(Validators.isPositiveQuantity('0'), isFalse);
      expect(Validators.isPositiveQuantity('0.000'), isFalse);
      expect(Validators.isPositiveQuantity('2.000'), isTrue);
      expect(Validators.isValidQuantity('1.0001'), isFalse);
      expect(Validators.isValidQuantity('abc'), isFalse);
    });

    test('isNonNegativeMoney validation', () {
      expect(Validators.isNonNegativeMoney('0.00'), isTrue);
      expect(Validators.isNonNegativeMoney('0'), isTrue);
      expect(Validators.isNonNegativeMoney('1000000.00'), isTrue);
      expect(Validators.isNonNegativeMoney('-1.00'), isFalse);
      expect(Validators.isNonNegativeMoney('abc'), isFalse);
      expect(Validators.isNonNegativeMoney(null), isFalse);
    });
  });
}
