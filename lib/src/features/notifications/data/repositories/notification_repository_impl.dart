import '../../domain/repositories/notification_repository.dart';
import 'package:greenwashco_vendor/src/features/notifications/data/datasources/notification_remote_datasource.dart';

class NotificationRepositoryImpl implements NotificationRepository {
  final NotificationRemoteDataSource _remoteDataSource;

  NotificationRepositoryImpl(this._remoteDataSource);

  @override
  Future<List<dynamic>> getNotifications() {
    return _remoteDataSource.getNotifications();
  }

  @override
  Future<bool> markAsRead(String id) {
    return _remoteDataSource.markAsRead(id);
  }

  @override
  Future<bool> markAllAsRead() {
    return _remoteDataSource.markAllAsRead();
  }
}
