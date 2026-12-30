import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:foodlence/config/app_constants.dart';

/// Structured error thrown by [ApiService] for consistent UI error banners.
class ApiException implements Exception {
  final String message;
  final String code;
  final int? statusCode;
  final String? requestId;
  final bool isNetworkError;

  const ApiException({
    required this.message,
    this.code = 'API_ERROR',
    this.statusCode,
    this.requestId,
    this.isNetworkError = false,
  });

  @override
  String toString() => message;
}

/// Secure JWT storage with graceful in-memory fallback for headless/widget tests.
class TokenStorage {
  static const _accessKey = 'foodlence_access_token';
  static const _refreshKey = 'foodlence_refresh_token';
  static const _baseUrlKey = 'foodlence_base_url';

  final FlutterSecureStorage _storage;
  final Map<String, String> _memory = {};

  TokenStorage({FlutterSecureStorage? storage})
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(encryptedSharedPreferences: true),
            );

  Future<String?> _read(String key) async {
    try {
      return await _storage.read(key: key) ?? _memory[key];
    } catch (_) {
      return _memory[key];
    }
  }

  Future<void> _write(String key, String value) async {
    _memory[key] = value;
    try {
      await _storage.write(key: key, value: value);
    } catch (_) {
      // Fallback to in-memory storage during widget tests or restricted platforms.
    }
  }

  Future<void> _delete(String key) async {
    _memory.remove(key);
    try {
      await _storage.delete(key: key);
    } catch (_) {}
  }

  Future<String?> getAccessToken() => _read(_accessKey);
  Future<String?> getRefreshToken() => _read(_refreshKey);
  Future<String?> getSavedBaseUrl() => _read(_baseUrlKey);

  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    await _write(_accessKey, accessToken);
    await _write(_refreshKey, refreshToken);
  }

  Future<void> saveBaseUrl(String url) => _write(_baseUrlKey, url);

  Future<void> clearTokens() async {
    await _delete(_accessKey);
    await _delete(_refreshKey);
  }
}

/// Centralized Dio HTTP client with Bearer auth, single-flight token refresh, and typed errors.
class ApiService {
  static final ApiService instance = ApiService._internal();

  late Dio _dio;
  final TokenStorage tokenStorage = TokenStorage();
  String _baseUrl = AppConstants.defaultBackendBaseUrl;
  Completer<bool>? _refreshCompleter;
  VoidCallback? onSessionExpired;

  ApiService._internal() {
    _dio = _buildDio(_baseUrl);
  }

  String get baseUrl => _baseUrl;

  bool _isValidBaseUrl(String raw) {
    final uri = Uri.tryParse(raw);
    if (uri == null || !uri.hasScheme || uri.host.isEmpty) return false;
    if (kReleaseMode) return uri.scheme.toLowerCase() == 'https';
    final scheme = uri.scheme.toLowerCase();
    return scheme == 'https' || scheme == 'http';
  }

  Future<void> initialize() async {
    final saved = await tokenStorage.getSavedBaseUrl();
    if (saved != null && saved.trim().isNotEmpty) {
      final normalized = saved.trim().replaceAll(RegExp(r'/+$'), '');
      if (!_isValidBaseUrl(normalized)) {
        _baseUrl = AppConstants.defaultBackendBaseUrl;
        _dio = _buildDio(_baseUrl);
        await tokenStorage.saveBaseUrl(_baseUrl);
        return;
      }
      _baseUrl = normalized;
      _dio = _buildDio(_baseUrl);
    }
  }

  Future<void> setBaseUrl(String url) async {
    final cleaned = url.trim().replaceAll(RegExp(r'/+$'), '');
    if (cleaned.isEmpty || !_isValidBaseUrl(cleaned)) return;
    _baseUrl = cleaned;
    _dio = _buildDio(_baseUrl);
    await tokenStorage.saveBaseUrl(_baseUrl);
  }

  Dio _buildDio(String baseUrl) {
    final dio = Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: const Duration(seconds: 12),
        receiveTimeout: const Duration(seconds: 20),
        sendTimeout: const Duration(seconds: 15),
        headers: const {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
      ),
    );

    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final skipAuth = options.extra['skipAuth'] == true;
          if (!skipAuth) {
            final token = await tokenStorage.getAccessToken();
            if (token != null && token.isNotEmpty) {
              options.headers['Authorization'] = 'Bearer $token';
            }
          }
          handler.next(options);
        },
        onError: (error, handler) async {
          final statusCode = error.response?.statusCode;
          final requestOptions = error.requestOptions;
          final alreadyRetried = requestOptions.extra['retried'] == true;
          final skipAuth = requestOptions.extra['skipAuth'] == true;
          final isAuthRoute = requestOptions.path.contains('/auth/login') ||
              requestOptions.path.contains('/auth/register') ||
              requestOptions.path.contains('/auth/refresh');

          if (statusCode == 401 && !alreadyRetried && !skipAuth && !isAuthRoute) {
            final refreshed = await _tryRefreshTokens();
            if (refreshed) {
              final newToken = await tokenStorage.getAccessToken();
              requestOptions.headers['Authorization'] = 'Bearer $newToken';
              requestOptions.extra['retried'] = true;
              try {
                final retryResponse = await _dio.fetch(requestOptions);
                return handler.resolve(retryResponse);
              } on DioException catch (retryErr) {
                return handler.next(retryErr);
              }
            }
          }
          handler.next(error);
        },
      ),
    );
    return dio;
  }

  Future<bool> _tryRefreshTokens() async {
    if (_refreshCompleter != null) {
      return _refreshCompleter!.future;
    }
    _refreshCompleter = Completer<bool>();
    Dio? refreshDio;

    try {
      final refreshToken = await tokenStorage.getRefreshToken();
      if (refreshToken == null || refreshToken.isEmpty) {
        await tokenStorage.clearTokens();
        onSessionExpired?.call();
        _refreshCompleter!.complete(false);
        return false;
      }

      refreshDio = Dio(
        BaseOptions(
          baseUrl: _baseUrl,
          connectTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 15),
          headers: const {
            'Accept': 'application/json',
            'Content-Type': 'application/json',
          },
        ),
      );
      final response = await refreshDio.post(
        '${AppConstants.apiV1Prefix}/auth/refresh',
        data: {'refresh_token': refreshToken},
      );
      final body = response.data;
      final tokens = body is Map<String, dynamic>
          ? body['tokens'] as Map<String, dynamic>?
          : null;
      if (tokens != null &&
          tokens['access_token'] is String &&
          tokens['refresh_token'] is String) {
        await tokenStorage.saveTokens(
          accessToken: tokens['access_token'] as String,
          refreshToken: tokens['refresh_token'] as String,
        );
        _refreshCompleter!.complete(true);
        return true;
      }
      await tokenStorage.clearTokens();
      onSessionExpired?.call();
      _refreshCompleter!.complete(false);
      return false;
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      if (status == 401 || status == 403) {
        await tokenStorage.clearTokens();
        onSessionExpired?.call();
      }
      _refreshCompleter!.complete(false);
      return false;
    } catch (_) {
      _refreshCompleter!.complete(false);
      return false;
    } finally {
      refreshDio?.close();
      _refreshCompleter = null;
    }
  }

  String _v1(String path) =>
      path.startsWith('/') ? '${AppConstants.apiV1Prefix}$path' : '${AppConstants.apiV1Prefix}/$path';

  Future<dynamic> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool rawPath = false,
    bool skipAuth = false,
  }) async {
    try {
      final res = await _dio.get(
        rawPath ? path : _v1(path),
        queryParameters: queryParameters,
        options: Options(extra: {'skipAuth': skipAuth}),
      );
      return res.data;
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<dynamic> post(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    bool skipAuth = false,
  }) async {
    try {
      final res = await _dio.post(
        _v1(path),
        data: data,
        queryParameters: queryParameters,
        options: Options(extra: {'skipAuth': skipAuth}),
      );
      return res.data;
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<dynamic> patch(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
  }) async {
    try {
      final res = await _dio.patch(
        _v1(path),
        data: data,
        queryParameters: queryParameters,
      );
      return res.data;
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<void> delete(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) async {
    try {
      await _dio.delete(_v1(path), queryParameters: queryParameters);
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  ApiException _mapError(DioException err) {
    final statusCode = err.response?.statusCode;
    final data = err.response?.data;

    if (err.type == DioExceptionType.connectionTimeout ||
        err.type == DioExceptionType.receiveTimeout ||
        err.type == DioExceptionType.sendTimeout) {
      return ApiException(
        message: 'Server timed out. Check your connection to $_baseUrl.',
        code: 'TIMEOUT',
        isNetworkError: true,
      );
    }

    if (err.type == DioExceptionType.connectionError) {
      return ApiException(
        message: 'Cannot reach FoodLence API at $_baseUrl. Make sure the backend server is running.',
        code: 'CONNECTION_ERROR',
        isNetworkError: true,
      );
    }

    if (data is Map<String, dynamic>) {
      final errorObj = data['error'];
      if (errorObj is Map<String, dynamic>) {
        return ApiException(
          message: (errorObj['message'] as String?) ?? 'Request failed.',
          code: (errorObj['code'] as String?) ?? 'API_ERROR',
          statusCode: statusCode,
          requestId: errorObj['request_id'] as String?,
        );
      }
      if (data['detail'] is String) {
        return ApiException(
          message: data['detail'] as String,
          statusCode: statusCode,
        );
      }
      if (data['detail'] is List) {
        final details = (data['detail'] as List)
            .map((e) => e is Map ? (e['msg']?.toString() ?? '') : e.toString())
            .where((s) => s.isNotEmpty)
            .join('; ');
        if (details.isNotEmpty) {
          return ApiException(
            message: details,
            code: 'VALIDATION_ERROR',
            statusCode: statusCode,
          );
        }
      }
    }

    return ApiException(
      message: err.message ?? 'Unexpected network error.',
      statusCode: statusCode,
      isNetworkError: statusCode == null,
    );
  }
}
