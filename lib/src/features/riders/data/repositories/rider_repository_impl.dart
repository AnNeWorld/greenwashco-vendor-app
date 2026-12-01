import '../../domain/repositories/rider_repository.dart';
import 'package:greenwashco_vendor/src/features/riders/data/datasources/rider_remote_datasource.dart';

class RiderRepositoryImpl implements RiderRepository {
  final RiderRemoteDataSource _remoteDataSource;

  RiderRepositoryImpl(this._remoteDataSource);

  @override
  Future<List<dynamic>> getRiders() {
    return _remoteDataSource.getRiders();
  }

  @override
  Future<bool> createRider(Map<String, dynamic> data) {
    return _remoteDataSource.createRider(data);
  }

  @override
  Future<bool> updateRider(String id, Map<String, dynamic> data) {
    return _remoteDataSource.updateRider(id, data);
  }

  @override
  Future<bool> deleteRider(String id) {
    return _remoteDataSource.deleteRider(id);
  }

  @override
  Future<bool> updateRiderStatus(String id, String status) {
    return _remoteDataSource.updateRiderStatus(id, status);
  }
}
