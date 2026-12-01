import '../../domain/repositories/customer_repository.dart';
import 'package:greenwashco_vendor/src/features/customers/data/datasources/customer_remote_datasource.dart';

class CustomerRepositoryImpl implements CustomerRepository {
  final CustomerRemoteDataSource _remoteDataSource;

  CustomerRepositoryImpl(this._remoteDataSource);

  @override
  Future<Map<String, dynamic>> getCustomers() {
    return _remoteDataSource.getCustomers();
  }

  @override
  Future<bool> addManualCustomer(Map<String, dynamic> data) {
    return _remoteDataSource.addManualCustomer(data);
  }

  @override
  Future<Map<String, dynamic>> getCustomerOrders(String customerId) {
    return _remoteDataSource.getCustomerOrders(customerId);
  }

  @override
  Future<Map<String, dynamic>> getDueOrdersForCustomer(String customerId, {String type = 'due'}) {
    return _remoteDataSource.getDueOrdersForCustomer(customerId, type: type);
  }

  @override
  Future<bool> settleCustomerDue(String customerId, double amount) {
    return _remoteDataSource.settleCustomerDue(customerId, amount);
  }

  @override
  Future<bool> createOrder(Map<String, dynamic> data) {
    return _remoteDataSource.createOrder(data);
  }

  @override
  Future<bool> createSubscription(Map<String, dynamic> data) {
    return _remoteDataSource.createSubscription(data);
  }

  @override
  Future<bool> updateManualCustomer(String id, Map<String, dynamic> data) {
    return _remoteDataSource.updateManualCustomer(id, data);
  }

  @override
  Future<List<dynamic>> getCustomerSubscriptions(String customerId) {
    return _remoteDataSource.getCustomerSubscriptions(customerId);
  }
}
