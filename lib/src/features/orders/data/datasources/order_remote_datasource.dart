import 'package:greenwashco_vendor/core/api/api_client.dart';

abstract class OrderRemoteDataSource {
  Future<Map<String, dynamic>> getOrders();
  Future<bool> updateOrderStatus(String orderId, String status);
  Future<bool> assignRider(String orderId, String riderId);
  Future<Map<String, dynamic>> bulkProcessOrders();
}

class OrderRemoteDataSourceImpl implements OrderRemoteDataSource {
  final ApiClient _apiClient;

  OrderRemoteDataSourceImpl(this._apiClient);

  // Cached after first successful call — avoids re-trying all endpoints each time
  static String? _statusEndpoint;
  static String? _statusMethod; // 'patch' or 'post'
  static String? _assignRiderEndpoint;

  @override
  Future<Map<String, dynamic>> getOrders() async {
    final response = await _apiClient.get('/retailer/orders');

    // Direct list response
    if (response is List) {
      return {'orders': response, 'stats': {}};
    }

    // Extract possible nested data field
    final data = (response is Map && response.containsKey('data'))
        ? response['data']
        : response;

    if (data is List) {
      return {'orders': data, 'stats': {}};
    }

    if (data is Map<String, dynamic>) {
      // Try known keys first
      var ordersList =
          data['orders'] ??
          data['order'] ??
          data['orderList'] ??
          data['recentOrders'] ??
          data['data'] ??
          data['result'] ??
          data['items'];
      // If still null, look for any List value in the map
      if (ordersList == null) {
        for (var value in data.values) {
          if (value is List && value.isNotEmpty) {
            ordersList = value;
            break;
          }
        }
      }
      ordersList ??= [];
      final statsMap = data['stats'] ?? {};
      return {'orders': ordersList, 'stats': statsMap};
    }

    // Fallback empty list
    return {'orders': [], 'stats': {}};
  }

  @override
  Future<bool> updateOrderStatus(String orderId, String status) async {
    final sanitizedId = orderId.replaceAll('#', '').trim();

    // Fast path: use the endpoint that worked last time
    if (_statusEndpoint != null && _statusMethod != null) {
      try {
        final data = _statusEndpoint!.contains('{id}')
            ? {'status': status}
            : {'orderId': sanitizedId, 'status': status};
        final endpoint = _statusEndpoint!.replaceAll('{id}', sanitizedId);
        final response = _statusMethod == 'patch'
            ? await _apiClient.patch(endpoint, data: data)
            : await _apiClient.post(endpoint, data: data);
        if (response != null && response['success'] == true) return true;
        // Cached endpoint stopped working — reset and rediscover
        _statusEndpoint = null;
        _statusMethod = null;
      } catch (_) {
        _statusEndpoint = null;
        _statusMethod = null;
      }
    }

    // Discovery: try each candidate and cache the winner
    final candidates = [
      ('patch', '/retailer/orders/{id}/status', {'status': status}),
      ('patch', '/retailer/order-status', {'orderId': sanitizedId, 'status': status}),
      ('post',  '/retailer/order-status', {'orderId': sanitizedId, 'status': status}),
      ('patch', '/retailer/order/status', {'orderId': sanitizedId, 'status': status}),
      ('post',  '/retailer/order/status', {'orderId': sanitizedId, 'status': status}),
      ('put',   '/retailer/orders/{id}/status', {'status': status}),
    ];

    for (final (method, template, data) in candidates) {
      final endpoint = template.replaceAll('{id}', sanitizedId);
      try {
        final response = method == 'patch'
            ? await _apiClient.patch(endpoint, data: data)
            : method == 'post'
            ? await _apiClient.post(endpoint, data: data)
            : await _apiClient.put(endpoint, data: data);
        if (response != null && response['success'] == true) {
          _statusEndpoint = template; // store template so {id} stays generic
          _statusMethod = method;
          return true;
        }
      } catch (_) {}
    }

    return false;
  }

  @override
  Future<bool> assignRider(String orderId, String riderId) async {
    final sanitizedId = orderId.replaceAll('#', '').trim();

    // Fast path
    if (_assignRiderEndpoint != null) {
      try {
        final endpoint = _assignRiderEndpoint!.replaceAll('{id}', sanitizedId);
        final data = _assignRiderEndpoint!.contains('{id}')
            ? {'riderId': riderId}
            : {'orderId': sanitizedId, 'riderId': riderId};
        final response = await _apiClient.post(endpoint, data: data);
        if (response != null && response['success'] == true) return true;
        _assignRiderEndpoint = null;
      } catch (_) {
        _assignRiderEndpoint = null;
      }
    }

    // Discovery
    final candidates = [
      ('/retailer/assign-rider',              {'orderId': sanitizedId, 'riderId': riderId}),
      ('/retailer/orders/{id}/assign-rider',  {'riderId': riderId}),
      ('/retailer/order/assign-rider',        {'orderId': sanitizedId, 'riderId': riderId}),
    ];

    for (final (template, data) in candidates) {
      final endpoint = template.replaceAll('{id}', sanitizedId);
      try {
        final response = await _apiClient.post(endpoint, data: data);
        if (response != null && response['success'] == true) {
          _assignRiderEndpoint = template;
          return true;
        }
      } catch (_) {}
    }

    return false;
  }

  @override
  Future<Map<String, dynamic>> bulkProcessOrders() async {
    final response = await _apiClient.post('/retailer/orders/bulk-process');
    return response as Map<String, dynamic>;
  }
}
