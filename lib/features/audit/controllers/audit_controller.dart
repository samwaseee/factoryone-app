import 'package:get/get.dart';

import '../../../core/api/api_exception.dart';
import '../models/audit_log.dart';
import '../repositories/audit_repository.dart';

class AuditController extends GetxController {
  AuditController({AuditRepository? repository})
      : _repository = repository ?? AuditRepository();

  final AuditRepository _repository;

  final logs = <AuditLog>[].obs;
  final isLoading = false.obs;
  final isMoreLoading = false.obs;
  final errorMessage = RxnString();

  final filterAction = RxnString();
  final filterFrom = RxnString();
  final filterTo = RxnString();

  int _page = 1;
  final int _limit = 20;
  final hasMore = false.obs;

  int _fetchGeneration = 0;

  bool get hasActiveFilters =>
      (filterAction.value != null && filterAction.value!.trim().isNotEmpty) ||
      (filterFrom.value != null && filterFrom.value!.trim().isNotEmpty) ||
      (filterTo.value != null && filterTo.value!.trim().isNotEmpty);

  @override
  void onInit() {
    super.onInit();
    final args = Get.arguments;
    if (args is Map) {
      if (args['action'] != null) {
        filterAction.value = args['action'].toString();
      }
      if (args['from'] != null) {
        filterFrom.value = args['from'].toString();
      }
      if (args['to'] != null) {
        filterTo.value = args['to'].toString();
      }
    }
    fetchLogs(refresh: true);
  }

  void setFilters({String? action, String? from, String? to}) {
    filterAction.value = action;
    filterFrom.value = from;
    filterTo.value = to;
    fetchLogs(refresh: true);
  }

  void clearFilters() {
    filterAction.value = null;
    filterFrom.value = null;
    filterTo.value = null;
    fetchLogs(refresh: true);
  }

  Future<void> fetchLogs({bool refresh = false}) async {
    final currentGeneration = ++_fetchGeneration;
    final targetPage = refresh ? 1 : _page + 1;

    if (targetPage == 1) {
      isLoading.value = true;
    } else {
      isMoreLoading.value = true;
    }
    errorMessage.value = null;

    try {
      final res = await _repository.getAuditLogs(
        action: filterAction.value,
        from: filterFrom.value,
        to: filterTo.value,
        page: targetPage,
        limit: _limit,
      );

      if (currentGeneration != _fetchGeneration) return; // Ignore stale response

      if (targetPage == 1) {
        logs.value = res.items;
      } else {
        logs.addAll(res.items);
      }

      _page = targetPage;
      hasMore.value = logs.length < res.total;
    } catch (e) {
      if (currentGeneration != _fetchGeneration) return;
      final apiEx = ApiException.fromDioException(e);
      errorMessage.value = apiEx.message;
    } finally {
      if (currentGeneration == _fetchGeneration) {
        isLoading.value = false;
        isMoreLoading.value = false;
      }
    }
  }

  void loadNextPage() {
    if (!isLoading.value && !isMoreLoading.value && hasMore.value) {
      fetchLogs(refresh: false);
    }
  }

  Future<void> refreshList() => fetchLogs(refresh: true);
}
