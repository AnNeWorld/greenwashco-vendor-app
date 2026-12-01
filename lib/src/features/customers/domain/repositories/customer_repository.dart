abstract class CustomerRepository {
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
