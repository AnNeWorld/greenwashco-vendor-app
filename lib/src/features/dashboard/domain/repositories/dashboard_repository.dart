abstract class DashboardRepository {
  Future<Map<String, dynamic>> getDashboardStats();
  Future<bool> toggleShopStatus();
}
