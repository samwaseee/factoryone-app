import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:factoryone/features/transfers/models/stock_transfer.dart';
import 'package:factoryone/features/transfers/repositories/transfer_repository.dart';
import 'package:factoryone/features/approvals/models/approval.dart';
import 'package:factoryone/features/notifications/models/app_notification.dart';

void main() {
  group('Real API Contract Fixtures Tests', () {
    test('Load and parse transfer_create.json fixture', () async {
      final file = File('test/fixtures/transfer_create.json');
      final jsonStr = await file.readAsString();
      final decoded = jsonDecode(jsonStr) as Map<String, dynamic>;
      final data = decoded['data'] as Map<String, dynamic>;

      final transfer = StockTransfer.fromJson(data);
      expect(transfer.transferNo, 'TR-000001');
      expect(transfer.fromWarehouseId, 1);
      expect(transfer.toWarehouseId, 2);
      expect(transfer.status, 'pending');
    });

    test('Load and parse transfer_list.json fixture', () async {
      final file = File('test/fixtures/transfer_list.json');
      final jsonStr = await file.readAsString();
      final decoded = jsonDecode(jsonStr) as Map<String, dynamic>;
      final data = decoded['data'] as Map<String, dynamic>;
      final items = data['items'] as List;

      final transfer = StockTransfer.fromJson(items.first as Map<String, dynamic>);
      expect(transfer.transferNo, 'TR-000001');
      expect(transfer.status, 'approved');
      expect(transfer.fromWarehouseName, 'Chattogram Main Warehouse');
      expect(transfer.toWarehouseName, 'Dhaka Depot');
      expect(transfer.requesterName, 'Demo Warehouse Officer');
    });

    test('Load and parse transfer_detail.json fixture with items and approval summary', () async {
      final file = File('test/fixtures/transfer_detail.json');
      final jsonStr = await file.readAsString();
      final decoded = jsonDecode(jsonStr) as Map<String, dynamic>;
      final data = decoded['data'] as Map<String, dynamic>;

      final transfer = StockTransfer.fromJson(data);
      expect(transfer.transferNo, 'TR-000001');
      expect(transfer.items?.length, 1);
      expect(transfer.items?.first.quantity, '30.000');
      expect(transfer.items?.first.productName, 'TMT Bar 12mm');
      expect(transfer.items?.first.sku, 'TMT-12');
      expect(transfer.items?.first.unit, 'tonne');

      expect(transfer.approval, isNotNull);
      expect(transfer.approval?.id, 2);
      expect(transfer.approval?.approverName, 'Demo Manager');
      expect(transfer.approval?.history?.length, 1);
      expect(transfer.approval?.history?.first.actorName, 'Demo Warehouse Officer');
      expect(transfer.approval?.history?.first.action, 'submitted');
    });

    test('Load and parse approval_detail.json fixture', () async {
      final file = File('test/fixtures/approval_detail.json');
      final jsonStr = await file.readAsString();
      final decoded = jsonDecode(jsonStr) as Map<String, dynamic>;
      final data = decoded['data'] as Map<String, dynamic>;

      final approval = Approval.fromJson(data);
      expect(approval.id, 1);
      expect(approval.type, 'leave');
      expect(approval.requesterName, 'Demo Employee');
      expect(approval.history?.length, 1);
    });

    test('Load and parse approvals_list.json fixture (plain array)', () async {
      final file = File('test/fixtures/approvals_list.json');
      final jsonStr = await file.readAsString();
      final decoded = jsonDecode(jsonStr) as Map<String, dynamic>;
      final data = decoded['data'] as List;

      final approvals = data.whereType<Map<String, dynamic>>().map((e) => Approval.fromJson(e)).toList();
      expect(approvals.length, 1);
      expect(approvals.first.id, 1);
      expect(approvals.first.type, 'leave');
    });

    test('Load and parse notification.json fixture', () async {
      final file = File('test/fixtures/notification.json');
      final jsonStr = await file.readAsString();
      final decoded = jsonDecode(jsonStr) as Map<String, dynamic>;
      final data = decoded['data'] as Map<String, dynamic>;

      final notif = AppNotification.fromJson(data);
      expect(notif.id, 2);
      expect(notif.title, 'Leave request approved');
      expect(notif.isRead, isFalse);
    });

    test('TransferRepository buildTransferPayload matches exact contract keys', () {
      final payload = buildTransferPayload(
        fromWarehouseId: 1,
        toWarehouseId: 2,
        items: [{'product_id': 2, 'quantity': '30'}],
        note: 'Integration approval transfer',
      );

      expect(payload.keys, containsAll(['from_warehouse_id', 'to_warehouse_id', 'items', 'note']));
      expect(payload['from_warehouse_id'], 1);
      expect(payload['to_warehouse_id'], 2);
      expect(payload['items'], isA<List>());
      expect(payload['note'], 'Integration approval transfer');
    });
  });
}
