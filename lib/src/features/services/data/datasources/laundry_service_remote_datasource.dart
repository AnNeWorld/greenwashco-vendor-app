import 'package:greenwashco_vendor/core/api/api_client.dart';

abstract class LaundryServiceRemoteDataSource {
  Future<List<dynamic>> getServices();
  Future<List<dynamic>> getCategories();
  Future<bool> createService(Map<String, dynamic> data);
  Future<bool> updateService(String id, Map<String, dynamic> data);
  Future<bool> deleteService(String id);
}

class LaundryServiceRemoteDataSourceImpl implements LaundryServiceRemoteDataSource {
  final ApiClient _apiClient;

  LaundryServiceRemoteDataSourceImpl(this._apiClient);

  @override
  Future<List<dynamic>> getServices() async {
    final response = await _apiClient.get('/retailer/services');
    return response['data'] ?? response ?? [];
  }

  @override
  Future<List<dynamic>> getCategories() async {
    final response = await _apiClient.get('/app/categories');
    return response['data'] ?? response ?? [];
  }

  @override
  Future<bool> createService(Map<String, dynamic> data) async {
    final response = await _apiClient.post('/retailer/services', data: data);
    return response != null && response['success'] == true;
  }

  @override
  Future<bool> updateService(String id, Map<String, dynamic> data) async {
    final response = await _apiClient.put('/retailer/services/$id', data: data);
    return response != null && response['success'] == true;
  }

  @override
  Future<bool> deleteService(String id) async {
    final response = await _apiClient.delete('/retailer/services/$id');
    return response != null && response['success'] == true;
  }
}
