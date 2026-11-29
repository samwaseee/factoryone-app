import 'package:flutter_test/flutter_test.dart';
import 'package:factoryone/core/api/api_exception.dart';
import 'package:factoryone/features/transfers/controllers/create_transfer_controller.dart';
import 'package:factoryone/features/transfers/repositories/transfer_repository.dart';
import 'package:factoryone/features/transfers/models/stock_transfer.dart';
import 'package:factoryone/features/availability/models/stock_availability.dart';
import 'package:factoryone/features/stock/models/warehouse.dart';
import 'package:factoryone/features/orders/repositories/order_repository.dart';

class FakeTransferRepository extends TransferRepository {
  bool shouldThrow409 = false;

  @override
  Future<StockTransfer> createStockTransfer({
    required int sourceWarehouseId,
    required int destinationWarehouseId,
    required List<Map<String, dynamic>> items,
    String? note,
  }) async {
    if (shouldThrow409) {
      throw const ApiException(
        statusCode: 409,
        message: 'Insufficient stock for stock transfer',
        data: {
          'shortages': [
            {'product_id': 1, 'product_name': 'TMT Bar 10mm', 'requested': '300.000', 'available': '240.000'}
          ]
        },
      );
    }
    return const StockTransfer(
      id: 1,
      transferNo: 'TR-000001',
      fromWarehouseId: 1,
      toWarehouseId: 2,
      status: 'pending',
      requestedBy: 4,
      createdAt: '2026-11-29T10:00:00.000Z',
    );
  }
}

class FakeOrderRepository extends OrderRepository {
  int? lastQueriedWarehouseId;

  @override
  Future<List<StockAvailability>> getAvailability({
    int? warehouseId,
    int? productId,
    String? search,
  }) async {
    lastQueriedWarehouseId = warehouseId;
    return [
      StockAvailability(
        warehouseId: warehouseId ?? 1,
        warehouseName: 'WH #$warehouseId',
        productId: 1,
        sku: 'TMT-10',
        productName: 'TMT Bar 10mm',
        unit: 'tonne',
        unitPrice: '95000.00',
        availableQuantity: '100.000',
        availabilityStatus: 'in_stock',
      )
    ];
  }
}

void main() {
  group('CreateTransferController stock shortage & validation tests', () {
    const avail = StockAvailability(
      warehouseId: 1,
      warehouseName: 'Main WH',
      productId: 1,
      sku: 'TMT-10',
      productName: 'TMT Bar 10mm',
      unit: 'tonne',
      unitPrice: '95000.00',
      availableQuantity: '240.000',
      availabilityStatus: 'in_stock',
    );

    test('DraftTransferItem handles under, equal, and over available quantity', () {
      // Under available (200.000 <= 240.000) -> not short
      final itemUnder = DraftTransferItem(availability: avail, quantity: '200.000');
      expect(itemUnder.isShort, isFalse);
      expect(itemUnder.shortWarningMessage, isNull);

      // Equal available (240.000 == 240.000) -> not short
      final itemEqual = DraftTransferItem(availability: avail, quantity: '240.000');
      expect(itemEqual.isShort, isFalse);
      expect(itemEqual.shortWarningMessage, isNull);

      // Over available (301.000 > 240.000) -> short with warning "Only 240.000 available"
      final itemOver = DraftTransferItem(availability: avail, quantity: '301.000');
      expect(itemOver.isShort, isTrue);
      expect(itemOver.shortWarningMessage, 'Only 240.000 available');
    });

    test('409 Exception from FakeTransferRepository exposes lastShortages and creates no transfer', () async {
      final fakeRepo = FakeTransferRepository()..shouldThrow409 = true;
      final controller = CreateTransferController(transferRepository: fakeRepo);

      controller.warehouses.value = [
        const Warehouse(id: 1, name: 'Main', location: 'A', isActive: true),
        const Warehouse(id: 2, name: 'Depot', location: 'B', isActive: true),
      ];
      controller.sourceWarehouse.value = controller.warehouses[0];
      controller.destinationWarehouse.value = controller.warehouses[1];
      controller.addItem(avail, '200.000');

      final result = await controller.submitTransfer();
      expect(result, isNull);
      expect(controller.errorMessage.value, 'Insufficient stock for stock transfer');
      expect(controller.lastShortages.value, isNotNull);
      expect(controller.lastShortages.value!.length, 1);
      expect(controller.lastShortages.value!.first['product_name'], 'TMT Bar 10mm');
    });

    test('CreateTransferController recomputes when source warehouse changes and queries new warehouse id', () async {
      final fakeOrderRepo = FakeOrderRepository();
      final controller = CreateTransferController(orderRepository: fakeOrderRepo);

      controller.warehouses.value = [
        const Warehouse(id: 1, name: 'Main', location: 'A', isActive: true),
        const Warehouse(id: 2, name: 'Depot', location: 'B', isActive: true),
      ];
      controller.sourceWarehouse.value = controller.warehouses[0];

      controller.addItem(avail, '100.000');
      expect(controller.items.length, 1);

      // Change source warehouse to warehouse 2
      controller.onSourceWarehouseChanged(controller.warehouses[1]);
      expect(controller.sourceWarehouse.value?.id, 2);
      expect(controller.items.isEmpty, isTrue);

      // Search availability uses new warehouse id (2)
      final results = await controller.searchAvailability('');
      expect(fakeOrderRepo.lastQueriedWarehouseId, 2);
      expect(results.first.warehouseId, 2);
    });
  });
}
