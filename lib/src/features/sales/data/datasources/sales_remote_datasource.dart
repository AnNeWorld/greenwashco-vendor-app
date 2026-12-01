import 'package:greenwashco_vendor/core/api/api_client.dart';

abstract class SalesRemoteDataSource {
  Future<Map<String, dynamic>> getRevenueStats({String? range, String? startDate, String? endDate});
  Future<Map<String, dynamic>> getDeliveryIncome();
  Future<bool> requestPayout(Map<String, dynamic> data);
  Future<Map<String, dynamic>> getPayoutHistory({int page = 1, int limit = 10});
  Future<List<dynamic>> getBanks();
  Future<bool> addBank(Map<String, dynamic> data);
  Future<bool> setDefaultBank(String bankId);
  Future<bool> deleteBank(String bankId);
  Future<Map<String, dynamic>> getCashDeposits();
  Future<Map<String, dynamic>> requestCashDeposit(double amount, String note);
  Future<Map<String, dynamic>> requestOnlineCashDeposit(double amount, String note);
  Future<Map<String, dynamic>> getCashLedger();
  Future<Map<String, dynamic>> verifyOnlineCashDeposit(Map<String, dynamic> data);
}

class SalesRemoteDataSourceImpl implements SalesRemoteDataSource {
  final ApiClient _apiClient;

  SalesRemoteDataSourceImpl(this._apiClient);

  @override
  Future<Map<String, dynamic>> getRevenueStats({String? range, String? startDate, String? endDate}) async {
    final Map<String, dynamic> params = {};
    if (range != null) params['range'] = range;
    if (startDate != null) params['startDate'] = startDate;
    if (endDate != null) params['endDate'] = endDate;

    final response = await _apiClient.get(
      '/retailer/revenue-stats',
      queryParameters: params.isNotEmpty ? params : null,
    );
    return response['data'] ?? response ?? {};
  }

  @override
  Future<Map<String, dynamic>> getDeliveryIncome() async {
    final response = await _apiClient.get('/delivery-charge/retailer-income');
    return response['data'] ?? response ?? {};
  }

  @override
  Future<bool> requestPayout(Map<String, dynamic> data) async {
    final response = await _apiClient.post('/payout/request', data: data);
    return response != null && response['success'] == true;
  }

  @override
  Future<Map<String, dynamic>> getPayoutHistory({int page = 1, int limit = 10}) async {
    final response = await _apiClient.get(
      '/payout/my-history',
      queryParameters: {'page': page, 'limit': limit},
    );
    if (response == null) return {'data': [], 'pagination': {}};
    return {
      'data': response['data'] ?? [],
      'pagination': response['pagination'] ?? {},
    };
  }

  @override
  Future<List<dynamic>> getBanks() async {
    final response = await _apiClient.get('/retailer/banks');
    return response['data'] ?? [];
  }

  @override
  Future<bool> addBank(Map<String, dynamic> data) async {
    final response = await _apiClient.post('/retailer/banks', data: data);
    return response != null && response['success'] == true;
  }

  @override
  Future<bool> setDefaultBank(String bankId) async {
    final response = await _apiClient.patch('/retailer/banks/$bankId/default');
    return response != null && response['success'] == true;
  }

  @override
  Future<bool> deleteBank(String bankId) async {
    final response = await _apiClient.delete('/retailer/banks/$bankId');
    return response != null && response['success'] == true;
  }

  @override
  Future<Map<String, dynamic>> getCashDeposits() async {
    final response = await _apiClient.get('/retailer/cash-deposits');
    return response ?? {};
  }

  @override
  Future<Map<String, dynamic>> requestCashDeposit(double amount, String note) async {
    final response = await _apiClient.post('/retailer/cash-deposits', data: {
      'amount': amount,
      'note': note,
    });
    return response ?? {};
  }

  @override
  Future<Map<String, dynamic>> requestOnlineCashDeposit(double amount, String note) async {
    final response = await _apiClient.post('/retailer/cash-deposits/online', data: {
      'amount': amount,
      'note': note,
    });
    return response ?? {};
  }

  @override
  Future<Map<String, dynamic>> getCashLedger() async {
    final response = await _apiClient.get('/retailer/cash-ledger');
    return response ?? {};
  }

  @override
  Future<Map<String, dynamic>> verifyOnlineCashDeposit(Map<String, dynamic> data) async {
    final response = await _apiClient.post('/retailer/cash-deposits/verify', data: data);
    return response ?? {};
  }
}
