import 'package:decimal/decimal.dart';

import '../../stock/models/stock_movement.dart';

enum AdjustmentDirection {
  increase,
  decrease;

  String get label => this == increase ? 'Increase' : 'Decrease';
}

String formatDecimal3(Decimal value) => value.toStringAsFixed(3);

String toSignedQuantityChange(Decimal quantity, AdjustmentDirection direction) {
  final formatted = formatDecimal3(quantity);
  if (direction == AdjustmentDirection.decrease) {
    return '-$formatted';
  }
  return formatted;
}

String toSignedDisplayChange(Decimal quantity, AdjustmentDirection direction) {
  final formatted = formatDecimal3(quantity);
  if (direction == AdjustmentDirection.decrease) {
    return '-$formatted';
  }
  return '+$formatted';
}

Decimal computeNewBalance({
  required Decimal current,
  required Decimal quantity,
  required AdjustmentDirection direction,
}) {
  if (direction == AdjustmentDirection.increase) {
    return current + quantity;
  } else {
    return current - quantity;
  }
}

bool isBelowZero({
  required Decimal current,
  required Decimal quantity,
  required AdjustmentDirection direction,
}) {
  if (direction == AdjustmentDirection.decrease) {
    return (current - quantity) < Decimal.zero;
  }
  return false;
}

String formatLivePreview({
  required Decimal current,
  required Decimal? quantity,
  required AdjustmentDirection direction,
}) {
  final qty = (quantity != null && quantity > Decimal.zero) ? quantity : Decimal.zero;
  final newBal = computeNewBalance(
    current: current,
    quantity: qty,
    direction: direction,
  );
  return 'Current ${formatDecimal3(current)} -> New ${formatDecimal3(newBal)}';
}

Map<String, dynamic> buildAdjustmentPayload({
  required int warehouseId,
  required int productId,
  required String quantityChange,
  required String reason,
}) {
  return {
    'warehouse_id': warehouseId,
    'product_id': productId,
    'quantity_change': quantityChange,
    'reason': reason,
  };
}

class StockAdjustmentPayload {
  const StockAdjustmentPayload({
    required this.warehouseId,
    required this.productId,
    required this.quantityChange,
    required this.reason,
  });

  final int warehouseId;
  final int productId;
  final String quantityChange; // signed decimal string, 3 places, non-zero
  final String reason; // min 3 chars

  Map<String, dynamic> toJson() => buildAdjustmentPayload(
        warehouseId: warehouseId,
        productId: productId,
        quantityChange: quantityChange,
        reason: reason,
      );
}

class StockAdjustmentResult {
  const StockAdjustmentResult({
    required this.balance,
    this.movement,
  });

  final String balance; // decimal string
  final StockMovement? movement;

  factory StockAdjustmentResult.fromJson(Map<String, dynamic> json) {
    return StockAdjustmentResult(
      balance: (json['balance'] ?? '').toString(),
      movement: json['movement'] is Map<String, dynamic>
          ? StockMovement.fromJson(json['movement'] as Map<String, dynamic>)
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'balance': balance,
        if (movement != null) 'movement': movement!.toJson(),
      };
}
