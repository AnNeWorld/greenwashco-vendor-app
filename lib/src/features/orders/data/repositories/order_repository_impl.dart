import '../../domain/repositories/order_repository.dart';
import 'package:greenwashco_vendor/src/features/orders/data/datasources/order_remote_datasource.dart';

class OrderRepositoryImpl implements OrderRepository {
  final OrderRemoteDataSource _remoteDataSource;

  OrderRepositoryImpl(this._remoteDataSource);

  @override
  Future<Map<String, dynamic>> getOrders() {
    return _remoteDataSource.getOrders();
  }

  @override
  Future<bool> updateOrderStatus(String orderId, String status) {
    return _remoteDataSource.updateOrderStatus(orderId, status);
  }

  @override
  Future<bool> assignRider(String orderId, String riderId) {
    return _remoteDataSource.assignRider(orderId, riderId);
  }

  @override
  Future<Map<String, dynamic>> bulkProcessOrders() {
    return _remoteDataSource.bulkProcessOrders();
  }
}
