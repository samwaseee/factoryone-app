import 'package:get/get.dart';

import '../../../core/api/api_exception.dart';
import '../models/approval.dart';
import '../repositories/approval_repository.dart';

class ApprovalListController extends GetxController {
  ApprovalListController({ApprovalRepository? repository})
      : _repository = repository ?? ApprovalRepository();

  final ApprovalRepository _repository;

  final pendingApprovals = <Approval>[].obs;
  final historyApprovals = <Approval>[].obs;

  final isLoading = false.obs;
  final errorMessage = RxnString();

  @override
  void onInit() {
    super.onInit();
    fetchAll();
  }

  Future<void> fetchAll() async {
    isLoading.value = true;
    errorMessage.value = null;

    try {
      final pending = await _repository.getPendingApprovals();
      final history = await _repository.getApprovalHistory();
      pendingApprovals.value = pending;
      historyApprovals.value = history;
    } catch (e) {
      final apiEx = ApiException.fromDioException(e);
      errorMessage.value = apiEx.message;
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> refreshList() => fetchAll();
}
