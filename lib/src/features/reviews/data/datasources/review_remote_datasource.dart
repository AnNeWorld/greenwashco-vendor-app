import 'package:greenwashco_vendor/core/api/api_client.dart';

abstract class ReviewRemoteDataSource {
  Future<Map<String, dynamic>> getReviewsData();
}

class ReviewRemoteDataSourceImpl implements ReviewRemoteDataSource {
  final ApiClient _apiClient;

  ReviewRemoteDataSourceImpl(this._apiClient);

  @override
  Future<Map<String, dynamic>> getReviewsData() async {
    final response = await _apiClient.get('/retailer/reviews');
    final data = response['data'] ?? response;
    if (data is Map<String, dynamic>) return data;
    if (data is List) return {'reviews': data};
    return {};
  }
}
