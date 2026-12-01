import 'package:greenwashco_vendor/core/api/api_client.dart';

abstract class NotificationRemoteDataSource {
  Future<List<dynamic>> getNotifications();
  Future<bool> markAsRead(String id);
  Future<bool> markAllAsRead();
}

class NotificationRemoteDataSourceImpl implements NotificationRemoteDataSource {
  final ApiClient _apiClient;

  NotificationRemoteDataSourceImpl(this._apiClient);

  @override
  Future<List<dynamic>> getNotifications() async {
    final response = await _apiClient.get('/notifications');
    return response['notifications'] ?? response['data'] ?? (response is List ? response : []);
  }

  @override
  Future<bool> markAsRead(String id) async {
    // Vendor API: PUT /api/notifications/:id/read
    final response = await _apiClient.put('/notifications/$id/read');
    return response != null && response['success'] == true;
  }

  @override
  Future<bool> markAllAsRead() async {
    // Vendor API: PUT /api/notifications/mark-all-read
    final response = await _apiClient.put('/notifications/mark-all-read');
    return response != null && response['success'] == true;
  }
}
