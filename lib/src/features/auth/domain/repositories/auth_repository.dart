import '../entities/user.dart';

abstract class AuthRepository {
  Future<Map<String, dynamic>> login(String email, String password);
  Future<Map<String, dynamic>> register(String name, String email, String phone, String password);
  Future<Map<String, dynamic>> onboard({
    required String userId,
    required String whatsappNumber,
    String? alternateContact,
    required Map<String, dynamic> businessDetails,
    String? businessLicensePath,
    String? gstCertPath,
  });
  Future<void> logout();
  Future<User?> getCurrentUser();
  Future<User?> getLatestProfile();
  Future<Map<String, dynamic>> forgotPassword(String email);
  Future<Map<String, dynamic>> resetPassword(String email, String otp, String newPassword);
}
