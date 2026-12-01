abstract class GarmentPricingRepository {
  Future<List<dynamic>> getPriceList();
  Future<bool> createPrice(Map<String, dynamic> data);
  Future<bool> updatePrice(String id, Map<String, dynamic> data);
  Future<bool> deletePrice(String id);
}
