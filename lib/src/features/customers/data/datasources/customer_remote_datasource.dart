import 'package:greenwashco_vendor/core/api/api_client.dart';

abstract class CustomerRemoteDataSource {
  Future<Map<String, dynamic>> getCustomers();
  Future<bool> addManualCustomer(Map<String, dynamic> data);
  Future<Map<String, dynamic>> getCustomerOrders(String customerId);
  Future<Map<String, dynamic>> getDueOrdersForCustomer(String customerId, {String type = 'due'});
  Future<bool> settleCustomerDue(String customerId, double amount);
  Future<bool> createOrder(Map<String, dynamic> data);
  Future<bool> createSubscription(Map<String, dynamic> data);
  Future<bool> updateManualCustomer(String id, Map<String, dynamic> data);
  Future<List<dynamic>> getCustomerSubscriptions(String customerId);
}

class CustomerRemoteDataSourceImpl implements CustomerRemoteDataSource {
  final ApiClient _apiClient;

  CustomerRemoteDataSourceImpl(this._apiClient);

  @override
  Future<Map<String, dynamic>> getCustomers() async {
    final response = await _apiClient.get('/retailer/customers');
    final data = response['data'] ?? response;
    if (data is Map && data.containsKey('customers')) {
      final rawStats = data['stats'];
      return {
        'customers': (data['customers'] as List?) ?? [],
        'stats': rawStats is Map
            ? Map<String, dynamic>.from(rawStats)
            : <String, dynamic>{},
      };
    }
    return {
      'customers': data is List ? data : [],
      'stats': <String, dynamic>{},
    };
  }

  @override
  Future<bool> addManualCustomer(Map<String, dynamic> data) async {
    final response = await _apiClient.post('/retailer/customers', data: data);
    return response != null && response['success'] == true;
  }

  @override
  Future<Map<String, dynamic>> getCustomerOrders(String customerId) async {
    final response = await _apiClient.get('/retailer/orders', queryParameters: {'customerId': customerId});
    return response['data'] ?? response ?? {'orders': []};
  }

  @override
  Future<Map<String, dynamic>> getDueOrdersForCustomer(String customerId, {String type = 'due'}) async {
    final response = await _apiClient.get(
      '/retailer/customers/$customerId/due-orders',
      queryParameters: {'type': type},
    );
    final data = response['data'] ?? response ?? {};
    return data is Map ? Map<String, dynamic>.from(data) : {};
  }

  @override
  Future<bool> settleCustomerDue(String customerId, double amount) async {
    final response = await _apiClient.post('/retailer/customers/settle-due', data: {
      'customerId': customerId,
      'amount': amount,
    });
    return response != null && response['success'] == true;
  }

  @override
  Future<bool> createOrder(Map<String, dynamic> data) async {
    final response = await _apiClient.post('/retailer/orders/manual', data: data);
    if (response == null || response['success'] != true) {
      final msg = response is Map ? (response['message'] ?? response['error']) : null;
      throw Exception(msg?.toString() ?? 'Order creation failed. Please try again.');
    }
    return true;
  }

  @override
  Future<bool> createSubscription(Map<String, dynamic> data) async {
    final response = await _apiClient.post('/retailer/subscriptions/manual', data: data);
    if (response == null || response['success'] != true) {
      final msg = response is Map ? (response['message'] ?? response['error']) : null;
      throw Exception(msg?.toString() ?? 'Subscription creation failed. Please try again.');
    }
    return true;
  }

  @override
  Future<bool> updateManualCustomer(String id, Map<String, dynamic> data) async {
    final response = await _apiClient.patch('/retailer/customers/$id', data: data);
    return response != null && response['success'] == true;
  }

  @override
  Future<List<dynamic>> getCustomerSubscriptions(String customerId) async {
    final response = await _apiClient.get(
      '/retailer/subscriptions',
      queryParameters: {'customerId': customerId},
    );
    final data = response['data'] ?? response;
    if (data is List) return data;
    if (data is Map) {
      final list = data['subscriptions'] ?? data['data'] ?? [];
      return list is List ? list : [];
    }
    return [];
  }
}
