import '../../domain/repositories/dashboard_repository.dart';
import 'package:greenwashco_vendor/src/features/dashboard/data/datasources/dashboard_remote_datasource.dart';

class DashboardRepositoryImpl implements DashboardRepository {
  final DashboardRemoteDataSource _remoteDataSource;

  DashboardRepositoryImpl(this._remoteDataSource);

  @override
  Future<Map<String, dynamic>> getDashboardStats() {
    return _remoteDataSource.getDashboardStats();
  }

  @override
  Future<bool> toggleShopStatus() {
    return _remoteDataSource.toggleShopStatus();
  }
}
