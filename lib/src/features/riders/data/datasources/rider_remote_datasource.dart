import 'package:greenwashco_vendor/core/api/api_client.dart';

abstract class RiderRemoteDataSource {
  Future<List<dynamic>> getRiders();
  Future<bool> createRider(Map<String, dynamic> data);
  Future<bool> updateRider(String id, Map<String, dynamic> data);
  Future<bool> deleteRider(String id);
  Future<bool> updateRiderStatus(String id, String status);
}

class RiderRemoteDataSourceImpl implements RiderRemoteDataSource {
  final ApiClient _apiClient;

  RiderRemoteDataSourceImpl(this._apiClient);

  @override
  Future<List<dynamic>> getRiders() async {
    final response = await _apiClient.get('/rider/retailer');
    if (response is List) return response;
    if (response is Map) {
      final data = response['data'] ?? response['riders'] ?? response['items'];
      if (data is List) return data;
    }
    return [];
  }

  @override
  Future<bool> createRider(Map<String, dynamic> data) async {
    final response = await _apiClient.post('/rider/add', data: data);
    return response != null && response['success'] == true;
  }

  @override
  Future<bool> updateRider(String id, Map<String, dynamic> data) async {
    final response = await _apiClient.patch('/rider/retailer/$id', data: data);
    return response != null && response['success'] == true;
  }

  @override
  Future<bool> deleteRider(String id) async {
    final response = await _apiClient.delete('/rider/retailer/$id');
    return response != null && response['success'] == true;
  }

  @override
  Future<bool> updateRiderStatus(String id, String status) async {
    final response = await _apiClient.patch('/rider/retailer/$id/status', data: {'status': status});
    return response != null && response['success'] == true;
  }
}
