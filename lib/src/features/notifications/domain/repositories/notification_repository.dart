abstract class NotificationRepository {
  Future<List<dynamic>> getNotifications();
  Future<bool> markAsRead(String id);
  Future<bool> markAllAsRead();
}
