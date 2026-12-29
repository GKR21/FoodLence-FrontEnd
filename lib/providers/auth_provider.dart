import 'package:flutter/foundation.dart';
import 'package:foodlence/models/scan_result_model.dart';
import 'package:foodlence/models/user_model.dart';
import 'package:foodlence/services/api_service.dart';
import 'package:foodlence/services/auth_service.dart';

class AuthProvider extends ChangeNotifier {
  final AuthService _authService;

  UserModel? _user;
  bool _isLoading = false;
  bool _isInitialized = false;
  String? _error;
  BackendHealthModel? _backendHealth;

  AuthProvider({AuthService? authService})
      : _authService = authService ?? AuthService() {
    ApiService.instance.onSessionExpired = _handleSessionExpired;
  }

  UserModel? get user => _user;
  bool get isAuthenticated => _user != null;
  bool get isLoading => _isLoading;
  bool get isInitialized => _isInitialized;
  String? get error => _error;
  BackendHealthModel? get backendHealth => _backendHealth;

  void _handleSessionExpired() {
    _user = null;
    _error = 'Your session expired. Please sign in again.';
    notifyListeners();
  }

  void clearError() {
    if (_error != null) {
      _error = null;
      notifyListeners();
    }
  }

  /// Restore stored session on app startup and probe backend readiness.
  Future<bool> restoreSession() async {
    await ApiService.instance.initialize();
    _backendHealth = await _authService.checkBackendHealth();

    final hasTokens = await _authService.hasStoredSession();
    if (!hasTokens) {
      _isInitialized = true;
      notifyListeners();
      return false;
    }

    try {
      _user = await _authService.fetchCurrentUser();
      _error = null;
      _isInitialized = true;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      if (e.statusCode == 401 || e.statusCode == 403) {
        await ApiService.instance.tokenStorage.clearTokens();
      }
      _error = e.message;
      _user = null;
      _isInitialized = true;
      notifyListeners();
      return false;
    } catch (_) {
      _user = null;
      _isInitialized = true;
      notifyListeners();
      return false;
    }
  }

  Future<BackendHealthModel> refreshBackendHealth() async {
    _backendHealth = await _authService.checkBackendHealth();
    notifyListeners();
    return _backendHealth!;
  }

  Future<bool> login({
    required String email,
    required String password,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final result = await _authService.login(
        email: email,
        password: password,
        deviceName: kIsWeb ? 'web' : defaultTargetPlatform.name,
      );
      _user = result.user;
      _isLoading = false;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _error = e.message;
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (e) {
      _error = 'Sign in failed: $e';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Signs in via Google OAuth. Returns true on success, false on cancel/error.
  /// If the user cancels the picker, `error` remains null.
  Future<bool> loginWithGoogle() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final result = await _authService.loginWithGoogle(
        deviceName: kIsWeb ? 'web' : defaultTargetPlatform.name,
      );
      if (result == null) {
        _isLoading = false;
        notifyListeners();
        return false;
      }
      _user = result.user;
      _isLoading = false;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _error = e.message;
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (e) {
      _error = 'Google sign-in failed: $e';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> register({
    required String email,
    required String password,
    required String displayName,
    bool disclaimerAccepted = true,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final result = await _authService.register(
        email: email,
        password: password,
        displayName: displayName,
        disclaimerAccepted: disclaimerAccepted,
        deviceName: kIsWeb ? 'web' : defaultTargetPlatform.name,
      );
      _user = result.user;
      _isLoading = false;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _error = e.message;
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (e) {
      _error = 'Registration failed: $e';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<String?> requestPasswordReset({required String email}) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final message = await _authService.requestPasswordReset(email: email);
      _isLoading = false;
      notifyListeners();
      return message;
    } on ApiException catch (e) {
      _error = e.message;
      _isLoading = false;
      notifyListeners();
      return null;
    } catch (e) {
      _error = 'Could not send reset code: $e';
      _isLoading = false;
      notifyListeners();
      return null;
    }
  }

  Future<String?> resetPassword({
    required String email,
    required String otp,
    required String newPassword,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final message = await _authService.resetPassword(
        email: email,
        otp: otp,
        newPassword: newPassword,
      );
      _isLoading = false;
      notifyListeners();
      return message;
    } on ApiException catch (e) {
      _error = e.message;
      _isLoading = false;
      notifyListeners();
      return null;
    } catch (e) {
      _error = 'Password reset failed: $e';
      _isLoading = false;
      notifyListeners();
      return null;
    }
  }

  Future<void> logout() async {
    await _authService.logout();
    _user = null;
    _error = null;
    notifyListeners();
  }
}
