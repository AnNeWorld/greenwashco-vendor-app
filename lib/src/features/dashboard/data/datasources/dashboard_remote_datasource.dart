import 'package:greenwashco_vendor/core/api/api_client.dart';

abstract class DashboardRemoteDataSource {
  Future<Map<String, dynamic>> getDashboardStats();
  Future<bool> toggleShopStatus();
}

class DashboardRemoteDataSourceImpl implements DashboardRemoteDataSource {
  final ApiClient _apiClient;

  DashboardRemoteDataSourceImpl(this._apiClient);

  @override
  Future<Map<String, dynamic>> getDashboardStats() async {
    final response = await _apiClient.get('/retailer/dashboard-stats');
    return response['data'] ?? response ?? {};
  }

  @override
  Future<bool> toggleShopStatus() async {
    final response = await _apiClient.patch('/retailer/toggle-status');
    // The response is { success: true, isShopActive: bool } at the root
    return response != null && response['isShopActive'] == true;
  }
}
