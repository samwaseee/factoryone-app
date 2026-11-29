import 'package:get/get.dart';

import '../../../core/api/api_exception.dart';
import '../models/approval.dart';
import '../repositories/approval_repository.dart';

class ApprovalDetailController extends GetxController {
  ApprovalDetailController({ApprovalRepository? repository})
      : _repository = repository ?? ApprovalRepository();

  final ApprovalRepository _repository;

  final approval = Rxn<Approval>();
  final isLoading = false.obs;
  final isActionLoading = false.obs;
  final errorMessage = RxnString();

  int? currentApprovalId;

  Future<void> fetchApprovalDetails(int id) async {
    currentApprovalId = id;
    isLoading.value = true;
    errorMessage.value = null;

    try {
      final data = await _repository.getApprovalDetails(id);
      approval.value = data;
    } catch (e) {
      final apiEx = ApiException.fromDioException(e);
      errorMessage.value = apiEx.message;
    } finally {
      isLoading.value = false;
    }
  }

  Future<ApiException?> decide({
    required String decision,
    String? comment,
  }) async {
    if (currentApprovalId == null) return null;
    isActionLoading.value = true;
    try {
      final updated = await _repository.decideApproval(
        currentApprovalId!,
        decision: decision,
        comment: comment,
      );
      approval.value = updated;
      await fetchApprovalDetails(currentApprovalId!);
      return null;
    } catch (e) {
      return ApiException.fromDioException(e);
    } finally {
      isActionLoading.value = false;
    }
  }

  Future<void> refreshDetails() async {
    if (currentApprovalId != null) {
      await fetchApprovalDetails(currentApprovalId!);
    }
  }
}
