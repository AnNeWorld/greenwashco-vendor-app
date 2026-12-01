import 'dart:io';

abstract class ServiceRepository {
  Future<List<dynamic>> getProducts();
  Future<List<dynamic>> getCategories();
  Future<bool> createProduct(Map<String, dynamic> data, {File? image});
  Future<bool> updateProduct(String id, Map<String, dynamic> data, {File? image});
  Future<bool> deleteProduct(String id);
}
