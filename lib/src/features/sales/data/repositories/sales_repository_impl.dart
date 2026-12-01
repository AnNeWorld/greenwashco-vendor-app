import '../../domain/repositories/sales_repository.dart';
import 'package:greenwashco_vendor/src/features/sales/data/datasources/sales_remote_datasource.dart';

class SalesRepositoryImpl implements SalesRepository {
  final SalesRemoteDataSource _remoteDataSource;

  SalesRepositoryImpl(this._remoteDataSource);

  @override
  Future<Map<String, dynamic>> getRevenueStats({String? range, String? startDate, String? endDate}) {
    return _remoteDataSource.getRevenueStats(range: range, startDate: startDate, endDate: endDate);
  }

  @override
  Future<Map<String, dynamic>> getDeliveryIncome() {
    return _remoteDataSource.getDeliveryIncome();
  }

  @override
  Future<bool> requestPayout(Map<String, dynamic> data) {
    return _remoteDataSource.requestPayout(data);
  }

  @override
  Future<Map<String, dynamic>> getPayoutHistory({int page = 1, int limit = 10}) {
    return _remoteDataSource.getPayoutHistory(page: page, limit: limit);
  }

  @override
  Future<List<dynamic>> getBanks() {
    return _remoteDataSource.getBanks();
  }

  @override
  Future<bool> addBank(Map<String, dynamic> data) {
    return _remoteDataSource.addBank(data);
  }

  @override
  Future<bool> setDefaultBank(String bankId) {
    return _remoteDataSource.setDefaultBank(bankId);
  }

  @override
  Future<bool> deleteBank(String bankId) {
    return _remoteDataSource.deleteBank(bankId);
  }

  @override
  Future<Map<String, dynamic>> getCashDeposits() {
    return _remoteDataSource.getCashDeposits();
  }

  @override
  Future<Map<String, dynamic>> requestCashDeposit(double amount, String note) {
    return _remoteDataSource.requestCashDeposit(amount, note);
  }

  @override
  Future<Map<String, dynamic>> requestOnlineCashDeposit(double amount, String note) {
    return _remoteDataSource.requestOnlineCashDeposit(amount, note);
  }

  @override
  Future<Map<String, dynamic>> getCashLedger() {
    return _remoteDataSource.getCashLedger();
  }

  @override
  Future<Map<String, dynamic>> verifyOnlineCashDeposit(Map<String, dynamic> data) {
    return _remoteDataSource.verifyOnlineCashDeposit(data);
  }
}
