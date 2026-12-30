import 'package:foodlence/config/app_constants.dart';
import 'package:foodlence/models/scan_result_model.dart';
import 'package:foodlence/models/user_model.dart';
import 'package:foodlence/services/api_service.dart';
import 'package:google_sign_in/google_sign_in.dart';

class AuthResult {
  final UserModel user;
  final String accessToken;
  final String refreshToken;

  const AuthResult({
    required this.user,
    required this.accessToken,
    required this.refreshToken,
  });
}

class AuthService {
  final ApiService _api;

  AuthService({ApiService? api}) : _api = api ?? ApiService.instance;

  Future<AuthResult> register({
    required String email,
    required String password,
    required String displayName,
    bool disclaimerAccepted = true,
    String? deviceName,
  }) async {
    final data = await _api.post(
      '/auth/register',
      skipAuth: true,
      data: {
        'email': email.trim(),
        'password': password,
        'display_name': displayName.trim(),
        'disclaimer_accepted': disclaimerAccepted,
        'device_name': ?deviceName,
      },
    ) as Map<String, dynamic>;

    return _persistAuth(data);
  }

  Future<AuthResult> login({
    required String email,
    required String password,
    String? deviceName,
  }) async {
    final data = await _api.post(
      '/auth/login',
      skipAuth: true,
      data: {
        'email': email.trim(),
        'password': password,
        'device_name': ?deviceName,
      },
    ) as Map<String, dynamic>;

    return _persistAuth(data);
  }

  GoogleSignIn _createGoogleSignIn() {
    final webClientId = AppConstants.googleWebClientId.trim();
    return GoogleSignIn(
      scopes: const ['email', 'profile'],
      serverClientId: webClientId.isNotEmpty ? webClientId : null,
    );
  }

  /// Launches the native Google Sign-In picker and exchanges the Google token
  /// with POST /api/v1/auth/google. Returns null if the user cancels.
  Future<AuthResult?> loginWithGoogle({String? deviceName}) async {
    final googleSignIn = _createGoogleSignIn();
    try {
      await googleSignIn.signOut();
    } catch (_) {
      // Ignore if no prior Google session exists.
    }

    final account = await googleSignIn.signIn();
    if (account == null) {
      return null;
    }

    final googleAuth = await account.authentication;
    final idToken = googleAuth.idToken;
    final accessToken = googleAuth.accessToken;

    if ((idToken == null || idToken.isEmpty) &&
        (accessToken == null || accessToken.isEmpty)) {
      throw ApiException(
        message:
            'Google did not return an authentication token. Check your OAuth Client ID and SHA-1 setup.',
      );
    }

    final data = await _api.post(
      '/auth/google',
      skipAuth: true,
      data: {
        if (idToken != null && idToken.isNotEmpty) 'id_token': idToken,
        if (accessToken != null && accessToken.isNotEmpty)
          'access_token': accessToken,
        'disclaimer_accepted': true,
        'device_name': ?deviceName,
      },
    ) as Map<String, dynamic>;

    return _persistAuth(data);
  }

  Future<UserModel> fetchCurrentUser() async {
    final data = await _api.get('/auth/me') as Map<String, dynamic>;
    return UserModel.fromJson(data);
  }

  Future<String> requestPasswordReset({required String email}) async {
    final data = await _api.post(
      '/auth/forgot-password',
      skipAuth: true,
      data: {'email': email.trim()},
    ) as Map<String, dynamic>;
    return (data['message'] as String?) ??
        'If an account with that email exists, a verification code has been sent.';
  }

  Future<String> resetPassword({
    required String email,
    required String otp,
    required String newPassword,
  }) async {
    final data = await _api.post(
      '/auth/reset-password',
      skipAuth: true,
      data: {
        'email': email.trim(),
        'otp': otp.trim(),
        'new_password': newPassword,
      },
    ) as Map<String, dynamic>;
    return (data['message'] as String?) ??
        'Password reset successfully. Please sign in.';
  }

  Future<void> logout() async {
    final refreshToken = await _api.tokenStorage.getRefreshToken();
    try {
      if (refreshToken != null && refreshToken.isNotEmpty) {
        await _api.post('/auth/logout', data: {'refresh_token': refreshToken});
      }
    } catch (_) {
      // Even if server is unreachable, clear local session securely.
    } finally {
      try {
        await _createGoogleSignIn().signOut();
      } catch (_) {}
      await _api.tokenStorage.clearTokens();
    }
  }

  Future<bool> hasStoredSession() async {
    final access = await _api.tokenStorage.getAccessToken();
    final refresh = await _api.tokenStorage.getRefreshToken();
    return (access != null && access.isNotEmpty) ||
        (refresh != null && refresh.isNotEmpty);
  }

  Future<BackendHealthModel> checkBackendHealth() async {
    try {
      final data = await _api.get('/health/ready', rawPath: true, skipAuth: true)
          as Map<String, dynamic>;
      return BackendHealthModel.fromJson(data);
    } on ApiException catch (e) {
      return BackendHealthModel(
        isOnline: false,
        status: 'offline',
        errorMessage: e.message,
      );
    } catch (e) {
      return BackendHealthModel(
        isOnline: false,
        status: 'offline',
        errorMessage: e.toString(),
      );
    }
  }

  Future<AuthResult> _persistAuth(Map<String, dynamic> data) async {
    final userJson = data['user'];
    final tokensJson = data['tokens'];
    if (userJson is! Map<String, dynamic> ||
        tokensJson is! Map<String, dynamic>) {
      throw const ApiException(
        message: 'Invalid authentication response from server.',
        code: 'INVALID_RESPONSE',
      );
    }
    final accessToken = tokensJson['access_token'];
    final refreshToken = tokensJson['refresh_token'];
    if (accessToken is! String ||
        accessToken.isEmpty ||
        refreshToken is! String ||
        refreshToken.isEmpty) {
      throw const ApiException(
        message: 'Missing authentication tokens in server response.',
        code: 'INVALID_RESPONSE',
      );
    }

    final user = UserModel.fromJson(userJson);
    await _api.tokenStorage.saveTokens(
      accessToken: accessToken,
      refreshToken: refreshToken,
    );
    return AuthResult(
      user: user,
      accessToken: accessToken,
      refreshToken: refreshToken,
    );
  }
}
