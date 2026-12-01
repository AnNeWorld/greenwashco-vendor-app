import 'dart:async';
import 'package:dio/dio.dart';
import '../storage/secure_storage_service.dart';

class AuthInterceptor extends QueuedInterceptor {
  final Dio _dio;
  final SecureStorageService _storage;

  static final _logoutController = StreamController<String>.broadcast();
  static Stream<String> get onForceLogoutStream => _logoutController.stream;

  static bool _isRefreshing = false;
  static final List<Completer<String?>> _refreshQueue = [];
  late final Dio _refreshDio;

  AuthInterceptor(this._dio, this._storage) {
    _refreshDio = Dio(BaseOptions(baseUrl: _dio.options.baseUrl));
  }

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    final bool requiresAuth = options.extra['requiresAuth'] ?? false;
    if (!requiresAuth) return handler.next(options);

    final String? token = await _storage.getAccessToken();
    if (token != null && token.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    return handler.next(options);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    final bool requiresAuth = err.requestOptions.extra['requiresAuth'] ?? false;
    final bool is401 = err.response?.statusCode == 401;

    if (!is401 || !requiresAuth) return handler.next(err);
    if (err.requestOptions.path.contains('/auth/refresh')) return handler.next(err);

    final refreshToken = await _storage.getRefreshToken();
    if (refreshToken == null || refreshToken.isEmpty) {
      _onRefreshFailed('No refresh token available');
      return handler.next(err);
    }

    // If a refresh is already in flight, queue this request behind it
    if (_isRefreshing) {
      final completer = Completer<String?>();
      _refreshQueue.add(completer);
      final newToken = await completer.future;
      if (newToken != null) {
        final opts = err.requestOptions;
        opts.headers['Authorization'] = 'Bearer $newToken';
        return handler.resolve(await _dio.fetch(opts));
      }
      return handler.next(err);
    }

    _isRefreshing = true;
    try {
      final response = await _refreshDio.post('/auth/refresh', data: {
        'refreshToken': refreshToken,
      });

      if (response.statusCode == 200) {
        final newAccessToken =
            response.data['accessToken'] ?? response.data['token'] as String?;
        final newRefreshToken =
            (response.data['refreshToken'] as String?) ?? refreshToken;

        if (newAccessToken == null) throw Exception('Missing accessToken in refresh response');

        await _storage.saveTokens(access: newAccessToken, refresh: newRefreshToken);

        // Resolve all queued requests with the new token
        for (final c in _refreshQueue) {
          c.complete(newAccessToken);
        }
        _refreshQueue.clear();

        final opts = err.requestOptions;
        opts.headers['Authorization'] = 'Bearer $newAccessToken';
        return handler.resolve(await _dio.fetch(opts));
      } else {
        throw Exception('Refresh returned ${response.statusCode}');
      }
    } catch (e) {
      for (final c in _refreshQueue) {
        c.complete(null);
      }
      _refreshQueue.clear();
      _onRefreshFailed('Exception during refresh: $e');
      return handler.next(err);
    } finally {
      _isRefreshing = false;
    }
  }

  void _onRefreshFailed(String reason) {
    _storage.clearAll();
    _logoutController.add(reason);
  }
}
