import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:greenwashco_vendor/core/api/api_client.dart';

abstract class AuthRemoteDataSource {
  Future<Map<String, dynamic>> login(String email, String password);
  Future<Map<String, dynamic>> register(
    String name,
    String email,
    String phone,
    String password,
  );
  Future<Map<String, dynamic>> onboard({
    required String userId,
    required String whatsappNumber,
    String? alternateContact,
    required Map<String, dynamic> businessDetails,
    String? businessLicensePath,
    String? gstCertPath,
  });
  Future<Map<String, dynamic>?> getProfile();
  Future<Map<String, dynamic>> forgotPassword(String email);
  Future<Map<String, dynamic>> resetPassword(
    String email,
    String otp,
    String newPassword,
  );
}

class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  final ApiClient _apiClient;

  AuthRemoteDataSourceImpl(this._apiClient);

  @override
  Future<Map<String, dynamic>> login(String email, String password) async {
    final response = await _apiClient.post(
      '/auth/login',
      data: {'email': email, 'password': password},
      requiresAuth: false,
    );
    return response;
  }

  @override
  Future<Map<String, dynamic>> register(
    String name,
    String email,
    String phone,
    String password,
  ) async {
    final response = await _apiClient.post(
      '/auth/register',
      data: {
        'name': name,
        'email': email,
        'phone': phone,
        'password': password,
      },
      requiresAuth: false,
    );
    return response;
  }

  @override
  Future<Map<String, dynamic>> onboard({
    required String userId,
    required String whatsappNumber,
    String? alternateContact,
    required Map<String, dynamic> businessDetails,
    String? businessLicensePath,
    String? gstCertPath,
  }) async {
    if (businessLicensePath != null || gstCertPath != null) {
      final fields = <String, dynamic>{
        'userId': userId,
        'whatsappNumber': whatsappNumber,
        if (alternateContact != null && alternateContact.isNotEmpty)
          'alternateContact': alternateContact,
        'businessDetails': jsonEncode(businessDetails),
      };
      final files = <MapEntry<String, MultipartFile>>[];
      if (businessLicensePath != null) {
        files.add(
          MapEntry(
            'businessLicense',
            await MultipartFile.fromFile(
              businessLicensePath,
              filename: 'business_license',
            ),
          ),
        );
      }
      if (gstCertPath != null) {
        files.add(
          MapEntry(
            'gstCertificate',
            await MultipartFile.fromFile(
              gstCertPath,
              filename: 'gst_certificate',
            ),
          ),
        );
      }
      final formData = FormData.fromMap({...fields, ...Map.fromEntries(files)});
      final response = await _apiClient.putMultipart(
        '/auth/onboarding',
        data: formData,
      );
      return response;
    }

    final response = await _apiClient.put(
      '/auth/onboarding',
      data: {
        'userId': userId,
        'whatsappNumber': whatsappNumber,
        if (alternateContact != null && alternateContact.isNotEmpty)
          'alternateContact': alternateContact,
        'businessDetails': businessDetails,
      },
    );
    return response;
  }

  @override
  Future<Map<String, dynamic>?> getProfile() async {
    try {
      final response = await _apiClient.get('/auth/me');
      return response;
    } catch (e) {
      return null;
    }
  }

  @override
  Future<Map<String, dynamic>> forgotPassword(String email) async {
    final response = await _apiClient.post(
      '/admin/forgot-password',
      data: {'email': email},
      requiresAuth: false,
    );
    return response;
  }

  @override
  Future<Map<String, dynamic>> resetPassword(
    String email,
    String otp,
    String newPassword,
  ) async {
    final response = await _apiClient.post(
      '/admin/reset-password',
      data: {'email': email, 'otp': otp, 'newPassword': newPassword},
      requiresAuth: false,
    );
    return response;
  }
}
