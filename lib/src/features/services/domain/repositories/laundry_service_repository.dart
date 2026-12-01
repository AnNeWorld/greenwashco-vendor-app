abstract class LaundryServiceRepository {
  Future<List<dynamic>> getServices();
  Future<List<dynamic>> getCategories();
  Future<bool> createService(Map<String, dynamic> data);
  Future<bool> updateService(String id, Map<String, dynamic> data);
  Future<bool> deleteService(String id);
}
