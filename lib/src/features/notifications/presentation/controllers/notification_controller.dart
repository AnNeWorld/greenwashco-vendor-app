import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/repositories/notification_repository.dart';
import 'package:greenwashco_vendor/src/features/notifications/data/repositories/notification_repository_impl.dart';
import 'package:greenwashco_vendor/src/features/notifications/data/datasources/notification_remote_datasource.dart';
import 'package:greenwashco_vendor/core/api/api_client.dart';
import 'package:greenwashco_vendor/core/notifications/notification_manager.dart';

class NotificationState {
  final bool isLoading;
  final List<dynamic> notifications;
  final int unreadCount;
  final String? error;

  NotificationState({
    this.isLoading = false,
    this.notifications = const [],
    this.unreadCount = 0,
    this.error,
  });

  static const _sentinel = Object();

  NotificationState copyWith({
    bool? isLoading,
    List<dynamic>? notifications,
    int? unreadCount,
    Object? error = _sentinel,
  }) {
    return NotificationState(
      isLoading: isLoading ?? this.isLoading,
      notifications: notifications ?? this.notifications,
      unreadCount: unreadCount ?? this.unreadCount,
      error: identical(error, _sentinel) ? this.error : error as String?,
    );
  }
}

class NotificationController extends Notifier<NotificationState> {
  late NotificationRepository _repository;

  @override
  NotificationState build() {
    _repository = ref.watch(notificationRepositoryProvider);
    WidgetsBinding.instance.addPostFrameCallback((_) => refresh());
    return NotificationState();
  }

  Future<void> refresh() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final notifications = await _repository.getNotifications();
      final unread = notifications.where((n) => n['isRead'] == false).length;
      
      // Compare with previous state to detect newly received unread notifications
      if (state.notifications.isNotEmpty) {
        final oldIds = state.notifications
            .map((n) => (n['_id'] ?? n['id'] ?? '').toString())
            .toSet();

        for (final n in notifications) {
          final id = (n['_id'] ?? n['id'] ?? '').toString();
          final isRead = n['isRead'] == true;
          if (!isRead && id.isNotEmpty && !oldIds.contains(id)) {
            // Found a new unread notification. Play alert sound and display banner!
            final title = n['title']?.toString() ?? 'New Alert 🔔';
            final body = n['message']?.toString() ?? n['body']?.toString() ?? '';
            NotificationManager.showCustomNotification(title, body);
          }
        }
      }

      state = state.copyWith(
        isLoading: false,
        notifications: notifications,
        unreadCount: unread,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> markAsRead(String id) async {
    final success = await _repository.markAsRead(id);
    if (success) {
      refresh();
    }
  }

  Future<void> markAllRead() async {
    final success = await _repository.markAllAsRead();
    if (success) {
      refresh();
    }
  }
}

// Providers
final notificationRemoteDataSourceProvider = Provider<NotificationRemoteDataSource>((ref) {
  return NotificationRemoteDataSourceImpl(ref.watch(apiClientProvider));
});

final notificationRepositoryProvider = Provider<NotificationRepository>((ref) {
  return NotificationRepositoryImpl(ref.watch(notificationRemoteDataSourceProvider));
});

final notificationControllerProvider = NotifierProvider<NotificationController, NotificationState>(() {
  return NotificationController();
});
