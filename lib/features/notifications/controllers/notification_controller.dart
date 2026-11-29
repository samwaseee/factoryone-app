import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../../../app_routes.dart';
import '../../../core/api/api_exception.dart';
import '../models/app_notification.dart';
import '../repositories/notification_repository.dart';

class NotificationController extends GetxController with WidgetsBindingObserver {
  NotificationController({NotificationRepository? repository})
      : _repository = repository ?? NotificationRepository();

  final NotificationRepository _repository;

  final notifications = <AppNotification>[].obs;
  final unreadCount = 0.obs;
  final isLoading = false.obs;
  final isMoreLoading = false.obs;
  final errorMessage = RxnString();

  int _page = 1;
  final int _limit = 20;
  final hasMore = false.obs;

  Timer? _pollTimer;

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
    fetchUnreadCount();
    _startPolling();
  }

  @override
  void onClose() {
    _stopPolling();
    WidgetsBinding.instance.removeObserver(this);
    super.onClose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.inactive || state == AppLifecycleState.detached) {
      _stopPolling();
    } else if (state == AppLifecycleState.resumed) {
      if (Get.currentRoute != AppRoutes.login && Get.currentRoute != AppRoutes.splash) {
        fetchUnreadCount();
        _startPolling();
      }
    }
  }

  void _startPolling() {
    _stopPolling();
    if (Get.currentRoute == AppRoutes.login || Get.currentRoute == AppRoutes.splash) return;
    _pollTimer = Timer.periodic(const Duration(seconds: 60), (_) {
      if (WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed &&
          Get.currentRoute != AppRoutes.login &&
          Get.currentRoute != AppRoutes.splash) {
        fetchUnreadCount();
      }
    });
  }

  void _stopPolling() {
    _pollTimer?.cancel();
    _pollTimer = null;
  }

  Future<void> fetchUnreadCount() async {
    try {
      final count = await _repository.getUnreadCount();
      unreadCount.value = count;
    } catch (_) {
      // Ignore polling errors
    }
  }

  Future<void> fetchNotifications({bool refresh = false}) async {
    final targetPage = refresh ? 1 : _page + 1;

    if (targetPage == 1) {
      isLoading.value = true;
    } else {
      isMoreLoading.value = true;
    }
    errorMessage.value = null;

    try {
      final res = await _repository.getNotifications(
        page: targetPage,
        limit: _limit,
      );

      if (targetPage == 1) {
        notifications.value = res.items;
      } else {
        notifications.addAll(res.items);
      }

      _page = targetPage;
      hasMore.value = notifications.length < res.total;
      await fetchUnreadCount();
    } catch (e) {
      final apiEx = ApiException.fromDioException(e);
      errorMessage.value = apiEx.message;
    } finally {
      isLoading.value = false;
      isMoreLoading.value = false;
    }
  }

  void loadNextPage() {
    if (!isLoading.value && !isMoreLoading.value && hasMore.value) {
      fetchNotifications(refresh: false);
    }
  }

  Future<void> markAsRead(int id) async {
    try {
      await _repository.markAsRead(id);
      final index = notifications.indexWhere((n) => n.id == id);
      if (index != -1) {
        final n = notifications[index];
        notifications[index] = AppNotification(
          id: n.id,
          title: n.title,
          body: n.body,
          isRead: true,
          createdAt: n.createdAt,
        );
        notifications.refresh();
      }
      await fetchUnreadCount();
    } catch (_) {
      // Ignore
    }
  }

  Future<void> markAllRead() async {
    try {
      await _repository.markAllRead();
      for (int i = 0; i < notifications.length; i++) {
        final n = notifications[i];
        notifications[i] = AppNotification(
          id: n.id,
          title: n.title,
          body: n.body,
          isRead: true,
          createdAt: n.createdAt,
        );
      }
      notifications.refresh();
      unreadCount.value = 0;
    } catch (_) {
      // Ignore
    }
  }

  Future<void> refreshList() async {
    await fetchUnreadCount();
    await fetchNotifications(refresh: true);
  }
}
