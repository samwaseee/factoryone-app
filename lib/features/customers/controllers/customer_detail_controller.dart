import 'package:get/get.dart';

import '../models/customer.dart';
import '../repositories/customer_repository.dart';

class CustomerDetailController extends GetxController {
  CustomerDetailController({CustomerRepository? repository})
      : _repository = repository ?? CustomerRepository();

  final CustomerRepository _repository;

  final customer = Rxn<Customer>();
  final isLoading = false.obs;
  final errorMessage = RxnString();

  int? currentCustomerId;

  Future<void> fetchCustomerDetails(int id) async {
    currentCustomerId = id;
    isLoading.value = true;
    errorMessage.value = null;

    try {
      final data = await _repository.getCustomerDetails(id);
      customer.value = data;
    } catch (e) {
      errorMessage.value = e.toString().replaceAll('Exception: ', '');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> refreshDetails() async {
    if (currentCustomerId != null) {
      await fetchCustomerDetails(currentCustomerId!);
    }
  }
}
