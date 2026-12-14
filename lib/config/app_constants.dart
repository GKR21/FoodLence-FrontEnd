import 'package:flutter/foundation.dart';

/// Application-wide constant values and environment-aware API endpoints.
class AppConstants {
  AppConstants._();

  static const String appName = 'FoodLense';
  static const String tagline = "Know what's inside your food.";
  static const Duration splashDuration = Duration(milliseconds: 1800);

  /// Override at build/run time with:
  ///   flutter run --dart-define=API_BASE_URL=http://192.168.1.50:8000
  static const String _envBaseUrl = String.fromEnvironment('API_BASE_URL');

  static String get defaultBackendBaseUrl {
    if (_envBaseUrl.isNotEmpty) {
      return _envBaseUrl.replaceAll(RegExp(r'/+$'), '');
    }
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8000';
    }
    return 'http://localhost:8000';
  }

  static String get backendBaseUrl => defaultBackendBaseUrl;
  static String get apiV1Prefix => '/api/v1';
  static String get backendHealthUrl => '$backendBaseUrl/health/ready';

  /// Optional Google Web OAuth Client ID (for obtaining an idToken on Android/Web).
  /// Override with: `--dart-define=GOOGLE_WEB_CLIENT_ID=<web-client-id>`
  static const String googleWebClientId = String.fromEnvironment(
    'GOOGLE_WEB_CLIENT_ID',
  );
}
