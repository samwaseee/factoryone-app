import 'package:get/get.dart';

import '../../../core/api/api_exception.dart';
import '../../collections/models/customer_ledger_item.dart';
import '../../collections/repositories/collection_repository.dart';
import '../models/customer.dart';
import '../repositories/customer_repository.dart';

class CustomerDetailController extends GetxController {
  CustomerDetailController({
    CustomerRepository? repository,
    CollectionRepository? collectionRepository,
  })  : _repository = repository ?? CustomerRepository(),
        _collectionRepository = collectionRepository ?? CollectionRepository();

  final CustomerRepository _repository;
  final CollectionRepository _collectionRepository;

  final customer = Rxn<Customer>();
  final isLoading = false.obs;
  final errorMessage = RxnString();

  final ledgerItems = <CustomerLedgerItem>[].obs;
  final isLedgerLoading = false.obs;
  final ledgerError = RxnString();

  int? currentCustomerId;

  Future<void> fetchCustomerDetails(int id) async {
    currentCustomerId = id;
    isLoading.value = true;
    errorMessage.value = null;

    try {
      final data = await _repository.getCustomerDetails(id);
      customer.value = data;
      await fetchLedger(id);
    } catch (e) {
      final apiEx = ApiException.fromDioException(e);
      errorMessage.value = apiEx.message;
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> fetchLedger(int id) async {
    isLedgerLoading.value = true;
    ledgerError.value = null;

    try {
      final res = await _collectionRepository.getCustomerLedger(id);
      ledgerItems.value = res.items;
    } catch (e) {
      final apiEx = ApiException.fromDioException(e);
      ledgerError.value = apiEx.message;
    } finally {
      isLedgerLoading.value = false;
    }
  }

  Future<void> refreshDetails() async {
    if (currentCustomerId != null) {
      await fetchCustomerDetails(currentCustomerId!);
    }
  }
}
