import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:factoryone/core/api/api_exception.dart';
import 'package:factoryone/core/constants/app_roles.dart';
import 'package:factoryone/core/constants/permissions.dart';
import 'package:factoryone/core/constants/role_modules.dart';
import 'package:factoryone/features/approvals/models/approval.dart';
import 'package:factoryone/features/notifications/models/app_notification.dart';
import 'package:factoryone/features/transfers/controllers/create_transfer_controller.dart';
import 'package:factoryone/features/transfers/models/stock_transfer.dart';
import 'package:factoryone/features/availability/models/stock_availability.dart';
import 'package:dio/dio.dart';

void main() {
  group('Stock Transfers, Approvals & Notifications Tests', () {
    test('StockTransfer.fromJson parses items and approval summary correctly from fixture', () async {
      final file = File('test/fixtures/transfer_detail.json');
      final jsonStr = await file.readAsString();
      final decoded = jsonDecode(jsonStr) as Map<String, dynamic>;
      final data = decoded['data'] as Map<String, dynamic>;

      final transfer = StockTransfer.fromJson(data);
      expect(transfer.id, 1);
      expect(transfer.transferNo, 'TR-000001');
      expect(transfer.status, 'pending');
      expect(transfer.approval, isNotNull);
      expect(transfer.approval?.status, 'pending');
      expect(transfer.items?.length, 1);
      expect(transfer.items?.first.quantity, '30.000');
    });

    test('Approval.fromJson and ApprovalHistoryItem parse correctly', () {
      final json = {
        'id': 1,
        'type': 'leave',
        'reference_id': 10,
        'requester_id': 2,
        'approver_id': 1,
        'status': 'pending',
        'description': 'Annual leave request',
        'created_at': '2026-11-28T05:30:52.610Z',
        'history': [
          {
            'id': 1,
            'actor_id': 2,
            'actor_name': 'Employee',
            'action': 'submitted',
            'created_at': '2026-11-28T05:30:52.610Z'
          }
        ]
      };

      final approval = Approval.fromJson(json);
      expect(approval.id, 1);
      expect(approval.type, 'leave');
      expect(approval.description, 'Annual leave request');
      expect(approval.history?.length, 1);
      expect(approval.history?.first.action, 'submitted');
    });

    test('Approvals list parsed from a plain array', () {
      final rawList = [
        {
          'id': 1,
          'type': 'leave',
          'reference_id': 10,
          'requester_id': 2,
          'status': 'pending',
          'description': 'Leave 1',
          'created_at': '2026-11-28T05:30:52.610Z'
        },
        {
          'id': 2,
          'type': 'transfer',
          'reference_id': 11,
          'requester_id': 4,
          'status': 'pending',
          'description': 'Transfer 1',
          'created_at': '2026-11-28T05:30:52.610Z'
        }
      ];

      final approvals = rawList.map((e) => Approval.fromJson(e)).toList();
      expect(approvals.length, 2);
      expect(approvals[0].description, 'Leave 1');
      expect(approvals[1].type, 'transfer');
    });

    test('AppNotification.fromJson parses correctly', () {
      final json = {
        'id': 3,
        'title': 'Approval requested',
        'body': 'A leave request requires your decision.',
        'is_read': false,
        'created_at': '2026-11-28T05:30:54.259Z',
      };
      final notif = AppNotification.fromJson(json);
      expect(notif.id, 3);
      expect(notif.isRead, isFalse);
    });

    test('Permissions for all 7 roles for the three new functions and new pure functions', () {
      expect(Permissions.canRequestTransfers(AppRole.warehouse_officer), isTrue);
      expect(Permissions.canRequestTransfers(AppRole.admin), isFalse);
      expect(Permissions.canRequestTransfers(AppRole.manager), isFalse);
      expect(Permissions.canRequestTransfers(AppRole.sales_officer), isFalse);
      expect(Permissions.canRequestTransfers(AppRole.employee), isFalse);
      expect(Permissions.canRequestTransfers(AppRole.hr_officer), isFalse);
      expect(Permissions.canRequestTransfers(AppRole.transporter), isFalse);

      expect(Permissions.canViewTransfers(AppRole.warehouse_officer), isTrue);
      expect(Permissions.canViewTransfers(AppRole.manager), isTrue);
      expect(Permissions.canViewTransfers(AppRole.admin), isTrue);
      expect(Permissions.canViewTransfers(AppRole.sales_officer), isFalse);
      expect(Permissions.canViewTransfers(AppRole.employee), isFalse);
      expect(Permissions.canViewTransfers(AppRole.hr_officer), isFalse);
      expect(Permissions.canViewTransfers(AppRole.transporter), isFalse);

      expect(Permissions.canDecideApprovals(AppRole.manager), isTrue);
      expect(Permissions.canDecideApprovals(AppRole.admin), isTrue);
      expect(Permissions.canDecideApprovals(AppRole.hr_officer), isTrue);
      expect(Permissions.canDecideApprovals(AppRole.warehouse_officer), isFalse);
      expect(Permissions.canDecideApprovals(AppRole.sales_officer), isFalse);
      expect(Permissions.canDecideApprovals(AppRole.employee), isFalse);
      expect(Permissions.canDecideApprovals(AppRole.transporter), isFalse);

      // canCancelTransfer tests
      expect(Permissions.canCancelTransfer('4', 4, 'pending'), isTrue); // requester
      expect(Permissions.canCancelTransfer('5', 4, 'pending'), isFalse); // non-requester
      expect(Permissions.canCancelTransfer('4', 4, 'approved'), isFalse); // non-pending

      // canReviewApproval tests
      expect(Permissions.canReviewApproval(AppRole.manager, 2, 'pending'), isTrue);
      expect(Permissions.canReviewApproval(AppRole.admin, 2, 'pending'), isTrue);
      expect(Permissions.canReviewApproval(AppRole.hr_officer, 2, 'pending'), isTrue);
      expect(Permissions.canReviewApproval(AppRole.warehouse_officer, 2, 'pending'), isFalse);
      expect(Permissions.canReviewApproval(AppRole.manager, 2, 'approved'), isFalse);
    });

    test('role map for all 7 roles includes transfers, approvals, and leave where appropriate', () {
      expect(roleModules[AppRole.warehouse_officer]!.map((m) => m.key), containsAll(['transfers', 'leave']));
      expect(roleModules[AppRole.manager]!.map((m) => m.key), containsAll(['transfers', 'approvals', 'leave']));
      expect(roleModules[AppRole.admin]!.map((m) => m.key), containsAll(['transfers', 'approvals']));
      expect(roleModules[AppRole.admin]!.map((m) => m.key), isNot(contains('leave')));
      expect(roleModules[AppRole.sales_officer]!.map((m) => m.key), contains('leave'));
      expect(roleModules[AppRole.employee]!.map((m) => m.key), contains('leave'));
      expect(roleModules[AppRole.hr_officer]!.map((m) => m.key), containsAll(['approvals', 'leave']));
      expect(roleModules[AppRole.transporter], isEmpty);
      expect(Permissions.canRequestLeave(AppRole.admin), isFalse);
    });

    test('transfer shortage warning logic with Decimal (equal, greater, less, 12.0001 vs 12.000, invalid)', () {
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

      final itemEqual = DraftTransferItem(availability: avail, quantity: '12.000');
      expect(itemEqual.isShort, isFalse);

      final itemGreater = DraftTransferItem(availability: avail, quantity: '20.000');
      expect(itemGreater.isShort, isTrue);

      final itemLess = DraftTransferItem(availability: avail, quantity: '10.000');
      expect(itemLess.isShort, isFalse);

      final itemTinyExceed = DraftTransferItem(availability: avail, quantity: '12.0001');
      expect(itemTinyExceed.isShort, isTrue);

      final itemInvalid = DraftTransferItem(availability: avail, quantity: 'abc');
      expect(itemInvalid.isShort, isFalse);
    });

    test('ApiException parsing of shortages 409 on a decision', () {
      final dioEx = DioException(
        requestOptions: RequestOptions(path: '/approvals/1/decision'),
        response: Response(
          requestOptions: RequestOptions(path: '/approvals/1/decision'),
          statusCode: 409,
          data: {
            'success': false,
            'data': {
              'shortages': [
                {'product_id': 1, 'product_name': 'TMT Bar 10mm', 'requested': '20.000', 'available': '12.000'}
              ]
            },
            'message': 'Insufficient stock for approval'
          },
        ),
      );

      final apiEx = ApiException.fromDioException(dioEx);
      expect(apiEx.statusCode, 409);
      expect(apiEx.message, 'Insufficient stock for approval');
      expect(apiEx.data, isNotNull);
      final shortages = (apiEx.data as Map<String, dynamic>)['shortages'] as List;
      expect(shortages.length, 1);
    });
  });
}
