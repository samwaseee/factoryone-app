import 'package:decimal/decimal.dart';

class Validators {
  const Validators._();

  static final _priceRegex = RegExp(r'^\d+(\.\d{1,2})?$');
  static final _quantityRegex = RegExp(r'^\d+(\.\d{1,3})?$');

  /// Price: ^\d+(\.\d{1,2})?$ and > 0 using Decimal
  static bool isValidPrice(String? value) {
    if (value == null || value.trim().isEmpty) return false;
    final trimmed = value.trim();
    if (!_priceRegex.hasMatch(trimmed)) return false;
    try {
      final dec = Decimal.parse(trimmed);
      return dec > Decimal.zero;
    } catch (_) {
      return false;
    }
  }

  /// Quantity: ^\d+(\.\d{1,3})?$ and >= 0 using Decimal
  static bool isValidQuantity(String? value) {
    if (value == null || value.trim().isEmpty) return false;
    final trimmed = value.trim();
    if (!_quantityRegex.hasMatch(trimmed)) return false;
    try {
      final dec = Decimal.parse(trimmed);
      return dec >= Decimal.zero;
    } catch (_) {
      return false;
    }
  }

  /// Positive Quantity: ^\d+(\.\d{1,3})?$ and > 0 using Decimal
  static bool isPositiveQuantity(String? value) {
    if (value == null || value.trim().isEmpty) return false;
    final trimmed = value.trim();
    if (!_quantityRegex.hasMatch(trimmed)) return false;
    try {
      final dec = Decimal.parse(trimmed);
      return dec > Decimal.zero;
    } catch (_) {
      return false;
    }
  }

  /// Non-negative Money: ^\d+(\.\d{1,2})?$ and >= 0 using Decimal (for credit limit)
  static bool isNonNegativeMoney(String? value) {
    if (value == null || value.trim().isEmpty) return false;
    final trimmed = value.trim();
    if (!_priceRegex.hasMatch(trimmed)) return false;
    try {
      final dec = Decimal.parse(trimmed);
      return dec >= Decimal.zero;
    } catch (_) {
      return false;
    }
  }
}
