abstract class OrderRepository {
  Future<Map<String, dynamic>> getOrders();
  Future<bool> updateOrderStatus(String orderId, String status);
  Future<bool> assignRider(String orderId, String riderId);
  Future<Map<String, dynamic>> bulkProcessOrders();
}
