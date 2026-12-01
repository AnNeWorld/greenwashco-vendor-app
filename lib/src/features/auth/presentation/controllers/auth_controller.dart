import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../data/repositories/auth_repository_impl.dart';
import '../../data/datasources/auth_remote_datasource.dart';
import 'package:greenwashco_vendor/core/api/api_client.dart';
import 'package:greenwashco_vendor/core/api/auth_interceptor.dart';
import 'package:greenwashco_vendor/core/storage/secure_storage_service.dart';

enum AuthStatus { unknown, authenticated, unauthenticated, loading, error }

class AuthState {
  final AuthStatus status;
  final User? user;
  final String? error;

  AuthState({required this.status, this.user, this.error});

  factory AuthState.initial() => AuthState(status: AuthStatus.unknown);
  factory AuthState.loading() => AuthState(status: AuthStatus.loading);
  factory AuthState.authenticated(User user) => AuthState(status: AuthStatus.authenticated, user: user);
  factory AuthState.unauthenticated({String? error}) => AuthState(status: AuthStatus.unauthenticated, error: error);
}

class AuthController extends Notifier<AuthState> {
  late AuthRepository _repository;

  @override
  AuthState build() {
    _repository = ref.watch(authRepositoryProvider);
    WidgetsBinding.instance.addPostFrameCallback((_) => checkAuth());

    final sub = AuthInterceptor.onForceLogoutStream.listen((_) {
      state = AuthState.unauthenticated(error: 'Session expired. Please login again.');
    });
    ref.onDispose(sub.cancel);

    return AuthState.initial();
  }

  Future<void> checkAuth() async {
    state = AuthState.loading();
    final user = await _repository.getCurrentUser();
    if (user != null) {
      if (user.role == 'retailer') {
        state = AuthState.authenticated(user);
      } else {
        await _repository.logout();
        state = AuthState.unauthenticated(error: 'Access denied: Retailer role required');
      }
    } else {
      state = AuthState.unauthenticated();
    }
  }

  Future<void> refreshProfile() async {
    final user = await _repository.getLatestProfile();
    if (user != null && state.status == AuthStatus.authenticated) {
      state = AuthState.authenticated(user);
    }
  }

  Future<void> login(String email, String password) async {
    state = AuthState.loading();
    final result = await _repository.login(email, password);
    if (result['success'] == true) {
      state = AuthState.authenticated(result['user'] as User);
    } else {
      state = AuthState.unauthenticated(error: result['message'] ?? 'Login failed');
    }
  }

  Future<void> register(String name, String email, String phone, String password) async {
    state = AuthState.loading();
    final result = await _repository.register(name, email, phone, password);
    if (result['success'] == true) {
      state = AuthState.authenticated(result['user'] as User);
    } else {
      state = AuthState.unauthenticated(error: result['message'] ?? 'Registration failed');
    }
  }

  Future<bool> onboard({
    required String userId,
    required String whatsappNumber,
    String? alternateContact,
    required Map<String, dynamic> businessDetails,
    String? businessLicensePath,
    String? gstCertPath,
  }) async {
    final currentUser = state.user;
    state = AuthState.loading();
    final result = await _repository.onboard(
      userId: userId,
      whatsappNumber: whatsappNumber,
      alternateContact: alternateContact,
      businessDetails: businessDetails,
      businessLicensePath: businessLicensePath,
      gstCertPath: gstCertPath,
    );
    if (result['success'] == true) {
      final user = result['user'] as User?;
      state = AuthState.authenticated(user ?? currentUser!);
      return true;
    } else {
      // Stay authenticated so the form is not lost, surface error via state.error
      state = AuthState(
        status: AuthStatus.authenticated,
        user: currentUser,
        error: result['message'] ?? 'Onboarding failed.',
      );
      return false;
    }
  }

  Future<void> logout() async {
    await _repository.logout();
    state = AuthState.unauthenticated();
  }

  Future<Map<String, dynamic>> forgotPassword(String email) async {
    return await _repository.forgotPassword(email);
  }

  Future<Map<String, dynamic>> resetPassword(String email, String otp, String newPassword) async {
    return await _repository.resetPassword(email, otp, newPassword);
  }
}

// Providers
final authRemoteDataSourceProvider = Provider<AuthRemoteDataSource>((ref) {
  return AuthRemoteDataSourceImpl(ref.watch(apiClientProvider));
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepositoryImpl(
    ref.watch(authRemoteDataSourceProvider),
    ref.watch(storageServiceProvider),
  );
});

final authControllerProvider = NotifierProvider<AuthController, AuthState>(() {
  return AuthController();
});
