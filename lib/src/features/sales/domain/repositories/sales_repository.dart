abstract class SalesRepository {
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
