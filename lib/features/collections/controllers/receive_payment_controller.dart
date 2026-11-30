import 'package:decimal/decimal.dart';
import 'package:get/get.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/utils/payment_request.dart';
import '../../customers/controllers/customer_list_controller.dart';
import '../../dashboard/controllers/dashboard_controller.dart';
import '../models/open_order.dart';
import '../models/receipt.dart';
import '../models/receipt_payload.dart';
import '../repositories/collection_repository.dart';
import 'collections_controller.dart';

class ReceivePaymentController extends GetxController {
  ReceivePaymentController({CollectionRepository? repository})
      : _repository = repository ?? CollectionRepository();

  final CollectionRepository _repository;

  final isLoading = false.obs;
  final isSubmitting = false.obs;
  final errorMessage = RxnString();
  final openOrders = <OpenOrder>[].obs;
  final totalOutstanding = '0.00'.obs;

  final conflictOpenBalance = RxnString();
  final conflictRequested = RxnString();

  Future<void> fetchOpenOrders(int customerId) async {
    isLoading.value = true;
    errorMessage.value = null;
    conflictOpenBalance.value = null;
    conflictRequested.value = null;

    try {
      final res = await _repository.getOpenOrders(customerId);
      openOrders.value = res.items;
      totalOutstanding.value = res.totalOutstanding;
    } catch (e) {
      final apiEx = ApiException.fromDioException(e);
      errorMessage.value = apiEx.message;
    } finally {
      isLoading.value = false;
    }
  }

  AllocationPreviewResult computePreview(String amountStr) {
    final amount = Decimal.tryParse(amountStr.trim()) ?? Decimal.zero;
    return previewAllocation(openOrders, amount);
  }

  Future<ReceiptResult?> submitReceipt(
    int customerId, {
    required String amount,
    required String method,
    String? reference,
    String? note,
  }) async {
    isSubmitting.value = true;
    errorMessage.value = null;
    conflictOpenBalance.value = null;
    conflictRequested.value = null;

    try {
      final result = await _repository.createReceipt(
        customerId,
        amount: amount,
        method: method,
        reference: reference,
        note: note,
      );

      if (Get.isRegistered<CustomerListController>()) {
        Get.find<CustomerListController>().refreshList();
      }
      if (Get.isRegistered<CollectionsController>()) {
        Get.find<CollectionsController>().refreshList();
      }
      if (Get.isRegistered<DashboardController>()) {
        Get.find<DashboardController>().fetchDashboardSummary();
      }

      return result;
    } catch (e) {
      final apiEx = ApiException.fromDioException(e);
      if (isUnconfirmedPaymentFailure(apiEx)) {
        errorMessage.value = unconfirmedPaymentMessage;
      } else if (isRequestIdConflict(apiEx)) {
        errorMessage.value = apiEx.message;
      } else if (apiEx.statusCode == 409 && apiEx.data is Map<String, dynamic>) {
        final data = apiEx.data as Map<String, dynamic>;
        conflictOpenBalance.value = data['open_balance']?.toString();
        conflictRequested.value = data['requested']?.toString();
        errorMessage.value = apiEx.message;
      } else if (apiEx.statusCode == 400 && apiEx.data is Map<String, dynamic> && apiEx.data['errors'] is List) {
        final errors = apiEx.data['errors'] as List;
        errorMessage.value = errors.map((err) => '${err['field']}: ${err['message']}').join('\n');
      } else {
        errorMessage.value = apiEx.message;
      }
      return null;
    } finally {
      isSubmitting.value = false;
    }
  }
}
