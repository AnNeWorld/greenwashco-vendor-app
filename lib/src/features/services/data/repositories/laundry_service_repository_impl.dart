import '../../domain/repositories/laundry_service_repository.dart';
import 'package:greenwashco_vendor/src/features/services/data/datasources/laundry_service_remote_datasource.dart';

class LaundryServiceRepositoryImpl implements LaundryServiceRepository {
  final LaundryServiceRemoteDataSource _remoteDataSource;

  LaundryServiceRepositoryImpl(this._remoteDataSource);

  @override
  Future<List<dynamic>> getServices() {
    return _remoteDataSource.getServices();
  }

  @override
  Future<List<dynamic>> getCategories() {
    return _remoteDataSource.getCategories();
  }

  @override
  Future<bool> createService(Map<String, dynamic> data) {
    return _remoteDataSource.createService(data);
  }

  @override
  Future<bool> updateService(String id, Map<String, dynamic> data) {
    return _remoteDataSource.updateService(id, data);
  }

  @override
  Future<bool> deleteService(String id) {
    return _remoteDataSource.deleteService(id);
  }
}
