import 'package:get/get.dart';

import '../../../core/api/api_exception.dart';
import '../models/admin_user.dart';
import '../repositories/user_repository.dart';

class UserListController extends GetxController {
  UserListController({UserRepository? repository})
      : _repository = repository ?? UserRepository();

  final UserRepository _repository;

  final users = <AdminUser>[].obs;
  final isLoading = false.obs;
  final isMoreLoading = false.obs;
  final isActionLoading = false.obs;
  final errorMessage = RxnString();

  final selectedTab = 'pending'.obs; // pending | active | disabled | rejected
  final searchQuery = ''.obs;

  int _page = 1;
  final int _limit = 20;
  final hasMore = false.obs;

  int _fetchGeneration = 0;

  @override
  void onInit() {
    super.onInit();
    final args = Get.arguments;
    if (args is Map) {
      if (args['tab'] != null) {
        final tab = args['tab'].toString();
        if (['pending', 'active', 'disabled', 'rejected'].contains(tab)) {
          selectedTab.value = tab;
        }
      }
    }
    fetchUsers(refresh: true);
  }

  void changeTab(String tab) {
    if (selectedTab.value != tab) {
      selectedTab.value = tab;
      fetchUsers(refresh: true);
    }
  }

  void setSearchQuery(String query) {
    if (searchQuery.value != query) {
      searchQuery.value = query;
      fetchUsers(refresh: true);
    }
  }

  Future<void> fetchUsers({bool refresh = false}) async {
    final currentGeneration = ++_fetchGeneration;
    final targetPage = refresh ? 1 : _page + 1;

    if (targetPage == 1) {
      isLoading.value = true;
    } else {
      isMoreLoading.value = true;
    }
    errorMessage.value = null;

    try {
      final res = await _repository.getUsers(
        status: selectedTab.value,
        search: searchQuery.value.trim().isNotEmpty ? searchQuery.value : null,
        page: targetPage,
        limit: _limit,
      );

      if (currentGeneration != _fetchGeneration) return; // Ignore stale response

      if (targetPage == 1) {
        users.value = res.items;
      } else {
        users.addAll(res.items);
      }

      _page = targetPage;
      hasMore.value = users.length < res.total;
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
      fetchUsers(refresh: false);
    }
  }

  Future<void> refreshList() => fetchUsers(refresh: true);

  Future<ApiException?> approveUser(int id, {required String role, int? managerId}) async {
    isActionLoading.value = true;
    try {
      await _repository.approveUser(id, role: role, managerId: managerId);
      await refreshList();
      return null;
    } catch (e) {
      return ApiException.fromDioException(e);
    } finally {
      isActionLoading.value = false;
    }
  }

  Future<ApiException?> rejectUser(int id, {required String reason}) async {
    isActionLoading.value = true;
    try {
      await _repository.rejectUser(id, reason: reason);
      await refreshList();
      return null;
    } catch (e) {
      return ApiException.fromDioException(e);
    } finally {
      isActionLoading.value = false;
    }
  }

  Future<ApiException?> updateUserRole(int id, {required String role}) async {
    isActionLoading.value = true;
    try {
      await _repository.updateUser(id, role: role);
      await refreshList();
      return null;
    } catch (e) {
      return ApiException.fromDioException(e);
    } finally {
      isActionLoading.value = false;
    }
  }

  Future<ApiException?> updateUserStatus(int id, {required String status}) async {
    isActionLoading.value = true;
    try {
      await _repository.updateUser(id, status: status);
      await refreshList();
      return null;
    } catch (e) {
      return ApiException.fromDioException(e);
    } finally {
      isActionLoading.value = false;
    }
  }
}
