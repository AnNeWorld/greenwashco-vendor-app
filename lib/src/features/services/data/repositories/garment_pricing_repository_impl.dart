import '../../domain/repositories/garment_pricing_repository.dart';
import 'package:greenwashco_vendor/src/features/services/data/datasources/garment_pricing_remote_datasource.dart';

class GarmentPricingRepositoryImpl implements GarmentPricingRepository {
  final GarmentPricingRemoteDataSource _remoteDataSource;

  GarmentPricingRepositoryImpl(this._remoteDataSource);

  @override
  Future<List<dynamic>> getPriceList() {
    return _remoteDataSource.getPriceList();
  }

  @override
  Future<bool> createPrice(Map<String, dynamic> data) {
    return _remoteDataSource.createPrice(data);
  }

  @override
  Future<bool> updatePrice(String id, Map<String, dynamic> data) {
    return _remoteDataSource.updatePrice(id, data);
  }

  @override
  Future<bool> deletePrice(String id) {
    return _remoteDataSource.deletePrice(id);
  }
}
