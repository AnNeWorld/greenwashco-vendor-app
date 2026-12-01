import 'dart:convert';
import '../../domain/entities/user.dart';
import '../../domain/repositories/auth_repository.dart';
import 'package:greenwashco_vendor/src/features/auth/data/datasources/auth_remote_datasource.dart';
import '../models/user_model.dart';
import 'package:greenwashco_vendor/core/storage/secure_storage_service.dart';

class AuthRepositoryImpl implements AuthRepository {
  final AuthRemoteDataSource _remoteDataSource;
  final SecureStorageService _storage;

  AuthRepositoryImpl(this._remoteDataSource, this._storage);

  static String _friendlyLoginError(String raw) {
    final lower = raw.toLowerCase();
    if (lower.contains('not found') || lower.contains('not exist') ||
        lower.contains('no account') || lower.contains('not registered') ||
        lower.contains('email') && lower.contains('invalid')) {
      return 'No account found with this email address. Please check and try again.';
    }
    if (lower.contains('password') || lower.contains('invalid credential') ||
        lower.contains('incorrect') || lower.contains('wrong password') ||
        lower.contains('credentials')) {
      return 'Incorrect password. Please try again.';
    }
    return raw;
  }

  @override
  Future<Map<String, dynamic>> login(String email, String password) async {
    try {
      final response = await _remoteDataSource.login(email, password);

      if (response['token'] != null) {
        final token = response['token'];
        final refreshToken = response['refreshToken'] ?? '';
        final userMap = response['user'];

        if (userMap['role'] != 'retailer' && userMap['role'] != 'vendor' && userMap['role'] != 'admin') {
          return {'success': false, 'message': 'Unauthorized: Not a valid vendor/admin account.'};
        }

        final userModel = UserModel.fromJson(userMap);
        await _storage.saveTokens(access: token, refresh: refreshToken);
        await _storage.saveUser(jsonEncode(userModel.toJson()));

        return {'success': true, 'user': userModel};
      }
      return {'success': false, 'message': _friendlyLoginError(response['message'] ?? 'Login failed.')};
    } catch (e) {
      return {'success': false, 'message': _friendlyLoginError(e.toString())};
    }
  }

  @override
  Future<Map<String, dynamic>> register(String name, String email, String phone, String password) async {
    try {
      final response = await _remoteDataSource.register(name, email, phone, password);
      if (response['token'] != null) {
        final token = response['token'];
        final userMap = response['user'];
        final userModel = UserModel.fromJson({
          ...userMap,
          'name': userMap['name'] ?? name,
          'email': userMap['email'] ?? email,
          'phone': userMap['phone'] ?? phone,
        });
        await _storage.saveTokens(access: token, refresh: '');
        await _storage.saveUser(jsonEncode(userModel.toJson()));
        return {'success': true, 'user': userModel};
      }
      return {'success': false, 'message': response['message'] ?? 'Registration failed.'};
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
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
    try {
      final response = await _remoteDataSource.onboard(
        userId: userId,
        whatsappNumber: whatsappNumber,
        alternateContact: alternateContact,
        businessDetails: businessDetails,
        businessLicensePath: businessLicensePath,
        gstCertPath: gstCertPath,
      );

      // Backend returns { message, status } on success
      if (response['status'] == 'under_review' || response['message'] != null) {
        final userData = await _storage.getUser();
        if (userData != null) {
          final userMap = jsonDecode(userData) as Map<String, dynamic>;
          userMap['status'] = 'under_review';
          userMap['shopName'] = businessDetails['businessName'];
          userMap['businessDetails'] = {
            ...businessDetails,
            'whatsappNumber': whatsappNumber,
            if (alternateContact != null && alternateContact.isNotEmpty)
              'alternateContact': alternateContact,
          };
          await _storage.saveUser(jsonEncode(userMap));
          return {'success': true, 'user': UserModel.fromJson(userMap)};
        }
        return {'success': true};
      }
      return {'success': false, 'message': response['message'] ?? 'Onboarding failed.'};
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  @override
  Future<void> logout() async {
    await _storage.clearAll();
  }

  @override
  Future<User?> getCurrentUser() async {
    final userData = await _storage.getUser();
    if (userData != null) {
      return UserModel.fromJson(jsonDecode(userData));
    }
    return null;
  }

  @override
  Future<User?> getLatestProfile() async {
    try {
      final response = await _remoteDataSource.getProfile();
      if (response != null && response['success'] == true) {
        final userMap = response['data'] ?? response['user'];
        final userModel = UserModel.fromJson(userMap);
        await _storage.saveUser(jsonEncode(userModel.toJson()));
        return userModel;
      }
    } catch (e) {
      print('Error refreshing profile: $e');
    }
    return getCurrentUser(); // Fallback to storage
  }

  @override
  Future<Map<String, dynamic>> forgotPassword(String email) async {
    try {
      final response = await _remoteDataSource.forgotPassword(email);
      return response;
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  @override
  Future<Map<String, dynamic>> resetPassword(String email, String otp, String newPassword) async {
    try {
      final response = await _remoteDataSource.resetPassword(email, otp, newPassword);
      return response;
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }
}
