abstract class RiderRepository {
  Future<List<dynamic>> getRiders();
  Future<bool> createRider(Map<String, dynamic> data);
  Future<bool> updateRider(String id, Map<String, dynamic> data);
  Future<bool> deleteRider(String id);
  Future<bool> updateRiderStatus(String id, String status);
}
