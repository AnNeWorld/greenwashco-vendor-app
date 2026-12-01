import 'dart:io';
import 'package:dio/dio.dart';
import 'package:greenwashco_vendor/core/api/api_client.dart';

abstract class ProductRemoteDataSource {
  Future<List<dynamic>> getProducts();
  Future<List<dynamic>> getCategories();
  Future<bool> createProduct(Map<String, dynamic> data, {File? image});
  Future<bool> updateProduct(
    String id,
    Map<String, dynamic> data, {
    File? image,
  });
  Future<bool> deleteProduct(String id);
}

class ProductRemoteDataSourceImpl implements ProductRemoteDataSource {
  final ApiClient _apiClient;

  ProductRemoteDataSourceImpl(this._apiClient);

  @override
  Future<List<dynamic>> getProducts() async {
    final response = await _apiClient.get('/retailer/products');
    return response['data'] ?? response ?? [];
  }

  @override
  Future<List<dynamic>> getCategories() async {
    final response = await _apiClient.get('/app/categories');
    return response['data'] ?? response ?? [];
  }

  @override
  Future<bool> createProduct(Map<String, dynamic> data, {File? image}) async {
    String? imageUrl;

    // Step 1: Upload image first if provided
    if (image != null) {
      try {
        final formData = FormData.fromMap({
          'file': await MultipartFile.fromFile(
            image.path,
            filename: 'product_${DateTime.now().millisecondsSinceEpoch}.jpg',
          ),
        });
        final uploadRes = await _apiClient.postMultipart(
          '/upload/image',
          data: formData,
        );
        // Backend returns { success: true, data: { url: "..." } } or similar
        imageUrl = uploadRes['data'] is String
            ? uploadRes['data']
            : (uploadRes['data']?['url'] ?? uploadRes['url']);
      } catch (e) {
        rethrow;
      }
    }

    // Step 2: Send JSON data with the images array
    final finalData = {
      ...data,
      if (imageUrl != null) 'images': [imageUrl],
    };

    final response = await _apiClient.post(
      '/retailer/products',
      data: finalData,
    );
    return response != null && response['success'] == true;
  }

  @override
  Future<bool> updateProduct(
    String id,
    Map<String, dynamic> data, {
    File? image,
  }) async {
    String? imageUrl;

    // Step 1: Upload image first if provided
    if (image != null) {
      try {
        final formData = FormData.fromMap({
          'file': await MultipartFile.fromFile(
            image.path,
            filename: 'product_${DateTime.now().millisecondsSinceEpoch}.jpg',
          ),
        });
        final uploadRes = await _apiClient.postMultipart(
          '/upload/image',
          data: formData,
        );
        imageUrl = uploadRes['data'] is String
            ? uploadRes['data']
            : (uploadRes['data']?['url'] ?? uploadRes['url']);
      } catch (e) {
        rethrow;
      }
    }

    // Step 2: Send JSON data with the images array
    final finalData = {
      ...data,
      if (imageUrl != null) 'images': [imageUrl],
    };

    final response = await _apiClient.put(
      '/retailer/products/$id',
      data: finalData,
    );
    return response != null && response['success'] == true;
  }

  @override
  Future<bool> deleteProduct(String id) async {
    final response = await _apiClient.delete('/retailer/products/$id');
    return response != null && response['success'] == true;
  }
}
