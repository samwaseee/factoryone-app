// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/api/api_exception.dart';
import '../models/leave_request.dart';
import '../repositories/leave_repository.dart';

class LeaveController extends GetxController {
  LeaveController({LeaveRepository? repository})
      : _repository = repository ?? LeaveRepository();

  final LeaveRepository _repository;

  final leaveRequests = <LeaveRequest>[].obs;
  final isLoading = false.obs;
  final isSubmitting = false.obs;
  final isCancelling = false.obs;
  final errorMessage = RxnString();

  // Form State
  final selectedType = 'annual'.obs; // annual, sick, casual, unpaid
  final fromDate = Rxn<DateTime>();
  final toDate = Rxn<DateTime>();
  final reasonController = TextEditingController();

  @override
  void onInit() {
    super.onInit();
    fetchMyLeaves();
  }

  @override
  void onClose() {
    reasonController.dispose();
    super.onClose();
  }

  void resetForm() {
    selectedType.value = 'annual';
    fromDate.value = null;
    toDate.value = null;
    reasonController.clear();
    errorMessage.value = null;
  }

  Future<void> fetchMyLeaves() async {
    isLoading.value = true;
    errorMessage.value = null;

    try {
      final items = await _repository.getMyLeaveRequests();
      leaveRequests.value = items;
    } catch (e) {
      final apiEx = ApiException.fromDioException(e);
      errorMessage.value = apiEx.message;
    } finally {
      isLoading.value = false;
    }
  }

  String _formatDate(DateTime dt) {
    final year = dt.year.toString().padLeft(4, '0');
    final month = dt.month.toString().padLeft(2, '0');
    final day = dt.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }

  Future<LeaveRequest?> submitLeaveRequest() async {
    if (fromDate.value == null) {
      errorMessage.value = 'Please select a start date.';
      return null;
    }
    if (toDate.value == null) {
      errorMessage.value = 'Please select an end date.';
      return null;
    }
    if (toDate.value!.isBefore(fromDate.value!)) {
      errorMessage.value = 'End date cannot be earlier than start date.';
      return null;
    }
    if (reasonController.text.trim().isEmpty) {
      errorMessage.value = 'Please provide a reason for your leave request.';
      return null;
    }

    isSubmitting.value = true;
    errorMessage.value = null;

    try {
      final created = await _repository.createLeaveRequest(
        type: selectedType.value,
        fromDate: _formatDate(fromDate.value!),
        toDate: _formatDate(toDate.value!),
        reason: reasonController.text.trim(),
      );

      await fetchMyLeaves();
      resetForm();
      return created;
    } catch (e) {
      final apiEx = ApiException.fromDioException(e);
      errorMessage.value = apiEx.message;
      return null;
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<ApiException?> cancelLeaveRequest(int id) async {
    isCancelling.value = true;
    try {
      await _repository.cancelLeaveRequest(id);
      await fetchMyLeaves();
      return null;
    } catch (e) {
      return ApiException.fromDioException(e);
    } finally {
      isCancelling.value = false;
    }
  }

  Future<void> refreshList() => fetchMyLeaves();
}
