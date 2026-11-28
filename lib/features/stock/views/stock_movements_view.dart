// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/widgets/widgets.dart';
import '../controllers/stock_movements_controller.dart';
import '../models/stock_movement.dart';

class StockMovementsView extends StatefulWidget {
  const StockMovementsView({
    super.key,
    this.productId,
    this.warehouseId,
    this.productName,
    this.warehouseName,
  });

  final int? productId;
  final int? warehouseId;
  final String? productName;
  final String? warehouseName;

  @override
  State<StockMovementsView> createState() => _StockMovementsViewState();
}

class _StockMovementsViewState extends State<StockMovementsView> {
  late final StockMovementsController controller;

  @override
  void initState() {
    super.initState();
    controller = Get.put(StockMovementsController());
    controller.initFilters(
      productId: widget.productId,
      warehouseId: widget.warehouseId,
      productName: widget.productName,
      warehouseName: widget.warehouseName,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    String pageTitle = 'Stock Movements';
    if (widget.productName != null && widget.productName!.isNotEmpty) {
      pageTitle = 'Ledger: ${widget.productName}';
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(pageTitle),
      ),
      body: Obx(() {
        return PagedList<StockMovement>(
          items: controller.movements,
          isLoading: controller.isLoading.value,
          isMoreLoading: controller.isMoreLoading.value,
          hasMore: controller.hasMore.value,
          errorMessage: controller.errorMessage.value,
          onRefresh: controller.refreshList,
          onLoadMore: controller.loadNextPage,
          onRetry: controller.refreshList,
          emptyTitle: 'No Stock Movements Recorded',
          emptyMessage: 'No stock movements were found for this item/warehouse.',
          emptyIcon: Icons.history_toggle_off_rounded,
          itemBuilder: (context, movement, index) {
            final isIncrease = movement.movementType.contains('in') ||
                movement.movementType.contains('receive') ||
                movement.movementType.contains('opening');

            final changeColor = isIncrease ? Colors.blue.shade700 : Colors.red.shade700;
            final changeSign = isIncrease ? '+' : '';

            return AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      StatusChip(status: movement.movementType),
                      if (movement.createdAt != null)
                        Text(
                          _formatDate(movement.createdAt!),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.outline,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    movement.productName ?? 'Product ID #${movement.productId}',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (movement.warehouseName != null)
                    Text(
                      movement.warehouseName!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  if (movement.note != null && movement.note!.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      'Note: ${movement.note}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontStyle: FontStyle.italic,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  const Divider(height: 1),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Quantity Change',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.outline,
                            ),
                          ),
                          Text(
                            '$changeSign${movement.quantityChange} ${movement.unit ?? ''}',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: changeColor,
                            ),
                          ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            'Balance After',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.outline,
                            ),
                          ),
                          Text(
                            '${movement.balanceAfter} ${movement.unit ?? ''}',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      }),
    );
  }

  String _formatDate(String isoString) {
    try {
      final dt = DateTime.parse(isoString).toLocal();
      return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return isoString;
    }
  }
}
