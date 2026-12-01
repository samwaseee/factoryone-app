// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

// NOTE: double is used for display formatting only (NUMERIC(14,2) fits safely in a double) and never for arithmetic.
String formatMoneyString(String? amountStr) {
  if (amountStr == null || amountStr.trim().isEmpty) return '৳ 0.00';
  final doubleVal = double.tryParse(amountStr.trim());
  if (doubleVal == null) return '৳ $amountStr';
  final formatter = NumberFormat.currency(
    locale: 'en_US',
    symbol: '৳ ',
    decimalDigits: 2,
  );
  return formatter.format(doubleVal);
}

String formatPaymentMethod(String? method) {
  switch ((method ?? '').trim().toLowerCase()) {
    case 'cash':
      return 'Cash';
    case 'bank':
      return 'Bank Transfer';
    case 'mobile':
      return 'Mobile Financial Service';
    default:
      if (method == null || method.trim().isEmpty) return '';
      final words = method.replaceAll('_', ' ').trim().split(RegExp(r'\s+'));
      return words
          .map(
            (w) => w.isEmpty
                ? ''
                : '${w[0].toUpperCase()}${w.substring(1).toLowerCase()}',
          )
          .join(' ');
  }
}

class MoneyText extends StatelessWidget {
  const MoneyText({
    super.key,
    required this.amount,
    this.style,
    this.color,
    this.fontWeight = FontWeight.bold,
    this.fontSize,
  });

  final String? amount;
  final TextStyle? style;
  final Color? color;
  final FontWeight fontWeight;
  final double? fontSize;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final formatted = formatMoneyString(amount);

    final defaultStyle = theme.textTheme.bodyMedium?.copyWith(
      fontWeight: fontWeight,
      color: color ?? theme.colorScheme.onSurface,
      fontSize: fontSize,
    );

    return Text(
      formatted,
      style: style ?? defaultStyle,
    );
  }
}
