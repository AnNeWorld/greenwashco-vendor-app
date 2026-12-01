import 'package:greenwashco_vendor/core/api/api_client.dart';

abstract class GarmentPricingRemoteDataSource {
  Future<List<dynamic>> getPriceList();
  Future<bool> createPrice(Map<String, dynamic> data);
  Future<bool> updatePrice(String id, Map<String, dynamic> data);
  Future<bool> deletePrice(String id);
}

class GarmentPricingRemoteDataSourceImpl implements GarmentPricingRemoteDataSource {
  final ApiClient _apiClient;

  GarmentPricingRemoteDataSourceImpl(this._apiClient);

  @override
  Future<List<dynamic>> getPriceList() async {
    final response = await _apiClient.get('/price-list/mine');
    return response['data'] ?? response ?? [];
  }

  @override
  Future<bool> createPrice(Map<String, dynamic> data) async {
    final response = await _apiClient.post('/price-list/add-garment', data: data);
    return response != null && response['success'] == true;
  }

  @override
  Future<bool> updatePrice(String id, Map<String, dynamic> data) async {
    final response = await _apiClient.patch('/price-list/$id', data: data);
    return response != null && response['success'] == true;
  }

  @override
  Future<bool> deletePrice(String id) async {
    final response = await _apiClient.delete('/price-list/$id');
    return response != null && response['success'] == true;
  }
}
