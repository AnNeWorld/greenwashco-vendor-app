import 'dart:io';
import '../../domain/repositories/service_repository.dart';
import 'package:greenwashco_vendor/src/features/services/data/datasources/service_remote_datasource.dart';

class ServiceRepositoryImpl implements ServiceRepository {
  final ProductRemoteDataSource _remoteDataSource;

  ServiceRepositoryImpl(this._remoteDataSource);

  @override
  Future<List<dynamic>> getProducts() {
    return _remoteDataSource.getProducts();
  }

  @override
  Future<List<dynamic>> getCategories() {
    return _remoteDataSource.getCategories();
  }

  @override
  Future<bool> createProduct(Map<String, dynamic> data, {File? image}) {
    return _remoteDataSource.createProduct(data, image: image);
  }

  @override
  Future<bool> updateProduct(String id, Map<String, dynamic> data, {File? image}) {
    return _remoteDataSource.updateProduct(id, data, image: image);
  }

  @override
  Future<bool> deleteProduct(String id) {
    return _remoteDataSource.deleteProduct(id);
  }
}
