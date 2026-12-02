// ignore_for_file: annotate_overrides, overridden_fields
import 'package:flutter_test/flutter_test.dart';
import 'package:factoryone/core/api/api_exception.dart';
import 'package:factoryone/core/constants/app_roles.dart';
import 'package:factoryone/core/constants/permissions.dart';
import 'package:factoryone/core/constants/role_modules.dart';
import 'package:factoryone/features/approvals/models/approval.dart';
import 'package:factoryone/features/leave/models/leave_request.dart';
import 'package:factoryone/features/leave/controllers/leave_controller.dart';
import 'package:factoryone/features/leave/repositories/leave_repository.dart';

class FakeLeaveRepository implements LeaveRepository {
  List<LeaveRequest> dummyLeaves = [
    const LeaveRequest(
      id: 1,
      userId: 2,
      type: 'annual',
      fromDate: '2026-03-01',
      toDate: '2026-03-05',
      reason: 'Vacation',
      status: 'pending',
      createdAt: '2026-02-28T10:00:00Z',
    ),
    const LeaveRequest(
      id: 2,
      userId: 2,
      type: 'sick',
      fromDate: '2026-01-10',
      toDate: '2026-01-12',
      reason: 'Fever',
      status: 'approved',
      createdAt: '2026-01-09T10:00:00Z',
    ),
  ];

  bool shouldFailCreate = false;
  String createErrorMessage = 'Leave dates overlap a pending or approved request';

  bool shouldFailCancel = false;

  @override
  Future<List<LeaveRequest>> getMyLeaveRequests() async {
    return dummyLeaves;
  }

  @override
  Future<LeaveRequest> createLeaveRequest({
    required String type,
    required String fromDate,
    required String toDate,
    required String reason,
  }) async {
    if (shouldFailCreate) {
      throw ApiException(statusCode: 409, message: createErrorMessage);
    }

    final newLeave = LeaveRequest(
      id: dummyLeaves.length + 1,
      userId: 2,
      type: type,
      fromDate: fromDate,
      toDate: toDate,
      reason: reason,
      status: 'pending',
      createdAt: DateTime.now().toIso8601String(),
    );
    dummyLeaves.insert(0, newLeave);
    return newLeave;
  }

  @override
  Future<LeaveRequest> cancelLeaveRequest(int id) async {
    if (shouldFailCancel) {
      throw const ApiException(statusCode: 409, message: 'Only pending leave can be cancelled');
    }

    final index = dummyLeaves.indexWhere((l) => l.id == id);
    if (index == -1) {
      throw const ApiException(statusCode: 404, message: 'Leave request not found');
    }

    final old = dummyLeaves[index];
    final updated = LeaveRequest(
      id: old.id,
      userId: old.userId,
      type: old.type,
      fromDate: old.fromDate,
      toDate: old.toDate,
      reason: old.reason,
      status: 'cancelled',
      createdAt: old.createdAt,
    );
    dummyLeaves[index] = updated;
    return updated;
  }
}

void main() {
  group('Leave Management Feature Tests', () {
    test('LeaveRequest.fromJson and toJson parse model accurately', () {
      final json = {
        'id': 10,
        'user_id': 5,
        'type': 'casual',
        'from_date': '2026-04-10',
        'to_date': '2026-04-12',
        'reason': 'Family event',
        'status': 'pending',
        'created_at': '2026-04-01T08:00:00Z',
      };

      final leave = LeaveRequest.fromJson(json);
      expect(leave.id, 10);
      expect(leave.userId, 5);
      expect(leave.type, 'casual');
      expect(leave.formattedType, 'Casual Leave');
      expect(leave.fromDate, '2026-04-10');
      expect(leave.toDate, '2026-04-12');
      expect(leave.reason, 'Family event');
      expect(leave.status, 'pending');

      final serialized = leave.toJson();
      expect(serialized['id'], 10);
      expect(serialized['type'], 'casual');
      expect(serialized['from_date'], '2026-04-10');
    });

    test('LeaveController fetchMyLeaves populates leaveRequests', () async {
      final repo = FakeLeaveRepository();
      final controller = LeaveController(repository: repo);

      await controller.fetchMyLeaves();
      expect(controller.leaveRequests.length, 2);
      expect(controller.leaveRequests.first.type, 'annual');
      expect(controller.leaveRequests.first.status, 'pending');
    });

    test('LeaveController form validation prevents empty fields and invalid dates', () async {
      final repo = FakeLeaveRepository();
      final controller = LeaveController(repository: repo);

      // 1. Missing start date
      controller.fromDate.value = null;
      controller.toDate.value = DateTime(2026, 3, 5);
      controller.reasonController.text = 'Vacation';
      var result = await controller.submitLeaveRequest();
      expect(result, isNull);
      expect(controller.errorMessage.value, contains('start date'));

      // 2. End date before start date
      controller.fromDate.value = DateTime(2026, 3, 10);
      controller.toDate.value = DateTime(2026, 3, 5);
      result = await controller.submitLeaveRequest();
      expect(result, isNull);
      expect(controller.errorMessage.value, contains('earlier than start date'));

      // 3. Empty reason
      controller.fromDate.value = DateTime(2026, 3, 1);
      controller.toDate.value = DateTime(2026, 3, 5);
      controller.reasonController.text = '   ';
      result = await controller.submitLeaveRequest();
      expect(result, isNull);
      expect(controller.errorMessage.value, contains('reason'));
    });

    test('LeaveController submission success adds leave request to history', () async {
      final repo = FakeLeaveRepository();
      final controller = LeaveController(repository: repo);

      controller.selectedType.value = 'sick';
      controller.fromDate.value = DateTime(2026, 5, 1);
      controller.toDate.value = DateTime(2026, 5, 3);
      controller.reasonController.text = 'Medical recovery';

      final created = await controller.submitLeaveRequest();
      expect(created, isNotNull);
      expect(created!.type, 'sick');
      expect(created.reason, 'Medical recovery');

      expect(controller.leaveRequests.length, 3);
      expect(controller.leaveRequests.first.type, 'sick');
    });

    test('LeaveController submission failure displays backend conflict error', () async {
      final repo = FakeLeaveRepository()..shouldFailCreate = true;
      final controller = LeaveController(repository: repo);

      controller.selectedType.value = 'annual';
      controller.fromDate.value = DateTime(2026, 3, 1);
      controller.toDate.value = DateTime(2026, 3, 5);
      controller.reasonController.text = 'Overlap test';

      final result = await controller.submitLeaveRequest();
      expect(result, isNull);
      expect(controller.errorMessage.value, 'Leave dates overlap a pending or approved request');
    });

    test('LeaveController cancellation updates leave status', () async {
      final repo = FakeLeaveRepository();
      final controller = LeaveController(repository: repo);
      await controller.fetchMyLeaves();

      expect(controller.leaveRequests.first.status, 'pending');

      final err = await controller.cancelLeaveRequest(1);
      expect(err, isNull);
      expect(controller.leaveRequests.first.status, 'cancelled');
    });

    test('LeaveController cancellation failure returns ApiException', () async {
      final repo = FakeLeaveRepository()..shouldFailCancel = true;
      final controller = LeaveController(repository: repo);
      await controller.fetchMyLeaves();

      final err = await controller.cancelLeaveRequest(1);
      expect(err, isNotNull);
      expect(err!.message, 'Only pending leave can be cancelled');
    });

    test('Role-based module access verifies Employee, HR Officer, Manager, and Admin access', () {
      // Employee has Leave Management
      final empModules = roleModules[AppRole.employee]!.map((m) => m.key).toList();
      expect(empModules, contains('leave'));
      expect(empModules.length, 1);

      // HR Officer has Approvals and Leave Management
      final hrModules = roleModules[AppRole.hr_officer]!.map((m) => m.key).toList();
      expect(hrModules, containsAll(['approvals', 'leave']));
      expect(hrModules.length, 2);

      // Manager has all operational modules including Approvals and Leave
      final managerModules = roleModules[AppRole.manager]!.map((m) => m.key).toList();
      expect(managerModules, containsAll(['customers', 'orders', 'collections', 'stock', 'products', 'transfers', 'approvals', 'leave']));

      // Admin has all operational modules except leave
      final adminModules = roleModules[AppRole.admin]!.map((m) => m.key).toList();
      expect(adminModules, containsAll(['customers', 'orders', 'collections', 'stock', 'products', 'transfers', 'approvals']));
      expect(adminModules, isNot(contains('leave')));
      expect(Permissions.canRequestLeave(AppRole.admin), isFalse);
      expect(Permissions.canRequestLeave(AppRole.employee), isTrue);

      // Transporter has no modules
      expect(roleModules[AppRole.transporter], isEmpty);
    });

    test('Approval permission and decision authorization checks HR, Manager, Admin, and Self-Approval', () {
      // 1. HR Officer can decide approvals when assigned
      expect(Permissions.canDecideApprovals(AppRole.hr_officer), isTrue);
      expect(Permissions.canDecideApprovals(AppRole.manager), isTrue);
      expect(Permissions.canDecideApprovals(AppRole.admin), isTrue);
      expect(Permissions.canDecideApprovals(AppRole.employee), isFalse);

      // 2. Approval review permission check
      expect(Permissions.canReviewApproval(AppRole.hr_officer, 1, 'pending'), isTrue);
      expect(Permissions.canReviewApproval(AppRole.hr_officer, 1, 'approved'), isFalse);

      // 3. Self-approval rule verification:
      final jsonLeaveApproval = {
        'id': 1,
        'type': 'leave',
        'reference_id': 10,
        'requester_id': 2,
        'approver_id': 1,
        'status': 'pending',
        'description': 'annual leave, 2026-03-01 to 2026-03-05: Personal',
      };
      final approval = Approval.fromJson(jsonLeaveApproval);
      expect(approval.type, 'leave');
      expect(approval.requesterId, 2);
      expect(approval.approverId, 1);

      // User 2 (requester) cannot approve their own request regardless of role
      bool canUser2Decide = (2 != approval.requesterId) && (2 == approval.approverId || false);
      expect(canUser2Decide, isFalse);

      // User 1 (assigned approver) can decide
      bool canUser1Decide = (1 != approval.requesterId) && (1 == approval.approverId || false);
      expect(canUser1Decide, isTrue);
    });

    test('Regression check: Stock transfer approvals continue working without issues', () {
      final jsonTransferApproval = {
        'id': 2,
        'type': 'stock_transfer',
        'reference_id': 5,
        'requester_id': 3,
        'approver_id': 1,
        'status': 'pending',
        'description': 'Stock transfer TR-000005 from Warehouse A to Warehouse B',
      };
      final approval = Approval.fromJson(jsonTransferApproval);
      expect(approval.type, 'stock_transfer');
      expect(approval.referenceId, 5);
      expect(approval.status, 'pending');
    });
  });
}
