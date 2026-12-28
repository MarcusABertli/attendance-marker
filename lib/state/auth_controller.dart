import 'package:flutter/material.dart';

import '../core/config/app_config.dart';
import '../core/network/api_client.dart';
import '../core/network/api_exception.dart';
import '../core/storage/token_storage.dart';
import '../data/models/staff_group.dart';
import '../data/repositories/auth_repository.dart';

enum AuthStatus {
  initializing,
  unauthenticated,
  authenticated,
}

class AuthController extends ChangeNotifier {
  final ApiClient _apiClient;
  final TokenStorage _storage;
  final AuthRepository _authRepository;

  AuthStatus _status = AuthStatus.initializing;
  StaffGroup? _group;
  bool _isBusy = false;
  String? _errorMessage;
  String? _sessionNotice;
  bool _hasStoredSessionPendingRetry = false;
  ThemeMode _themeMode = ThemeMode.dark;

  AuthController({
    required ApiClient apiClient,
    required TokenStorage storage,
    required AuthRepository authRepository,
  })  : _apiClient = apiClient,
        _storage = storage,
        _authRepository = authRepository {
    _apiClient.onUnauthorized = handleSessionExpired;
  }

  AuthStatus get status => _status;
  StaffGroup? get group => _group;
  bool get isBusy => _isBusy;
  String? get errorMessage => _errorMessage;
  String? get sessionNotice => _sessionNotice;
  bool get hasStoredSessionPendingRetry => _hasStoredSessionPendingRetry;
  String get baseUrl => _apiClient.baseUrl;
  ThemeMode get themeMode => _themeMode;

  Future<void> initialize() async {
    _status = AuthStatus.initializing;
    _errorMessage = null;
    notifyListeners();

    final savedUrl = await _storage.readBaseUrl();
    if (savedUrl != null && savedUrl.trim().isNotEmpty) {
      _apiClient.setBaseUrl(savedUrl);
    }

    final savedTheme = await _storage.readThemeMode();
    if (savedTheme == 'light') {
      _themeMode = ThemeMode.light;
    } else if (savedTheme == 'dark') {
      _themeMode = ThemeMode.dark;
    }

    final savedToken = await _storage.readToken();
    if (savedToken == null || savedToken.trim().isEmpty) {
      _status = AuthStatus.unauthenticated;
      notifyListeners();
      return;
    }

    _apiClient.setToken(savedToken);
    try {
      _group = await _authRepository.fetchProfile();
      _hasStoredSessionPendingRetry = false;
      _status = AuthStatus.authenticated;
    } on ApiException catch (e) {
      if (e.isUnauthorized || e.statusCode == 403) {
        await _clearLocalSession();
        _sessionNotice = e.message;
        _status = AuthStatus.unauthenticated;
      } else {
        _hasStoredSessionPendingRetry = true;
        _errorMessage = e.message;
        _status = AuthStatus.unauthenticated;
      }
    } catch (_) {
      _hasStoredSessionPendingRetry = true;
      _errorMessage = 'Could not restore session. Check your network connection.';
      _status = AuthStatus.unauthenticated;
    }
    notifyListeners();
  }

  Future<bool> login({
    required String username,
    required String password,
  }) async {
    _isBusy = true;
    _errorMessage = null;
    _sessionNotice = null;
    notifyListeners();

    try {
      final res = await _authRepository.login(
        username: username,
        password: password,
      );
      if (res.token.isEmpty) {
        _errorMessage = 'Server did not return an authentication token.';
        _isBusy = false;
        notifyListeners();
        return false;
      }
      await _storage.writeToken(res.token);
      _apiClient.setToken(res.token);
      _group = res.group;
      _hasStoredSessionPendingRetry = false;
      _status = AuthStatus.authenticated;
      _isBusy = false;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      _isBusy = false;
      notifyListeners();
      return false;
    } catch (_) {
      _errorMessage = 'Unexpected error while signing in. Please try again.';
      _isBusy = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> refreshProfile() async {
    if (_status != AuthStatus.authenticated) return false;
    _isBusy = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _group = await _authRepository.fetchProfile();
      _isBusy = false;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _isBusy = false;
      if (!e.isUnauthorized) {
        _errorMessage = e.message;
      }
      notifyListeners();
      return false;
    } catch (_) {
      _isBusy = false;
      _errorMessage = 'Could not refresh group details.';
      notifyListeners();
      return false;
    }
  }

  Future<void> updateBaseUrl(String rawUrl) async {
    final normalized = AppConfig.normalizeBaseUrl(rawUrl);
    _apiClient.setBaseUrl(normalized);
    await _storage.writeBaseUrl(normalized);
    _errorMessage = null;
    notifyListeners();
  }

  Future<void> toggleThemeMode() async {
    _themeMode =
        _themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    await _storage.writeThemeMode(
      _themeMode == ThemeMode.dark ? 'dark' : 'light',
    );
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    _sessionNotice = null;
    notifyListeners();
  }

  Future<void> handleSessionExpired() async {
    await _clearLocalSession();
    _sessionNotice = 'Session expired or deactivated. Please sign in again.';
    _status = AuthStatus.unauthenticated;
    notifyListeners();
  }

  Future<void> logout() async {
    _isBusy = true;
    notifyListeners();
    await _authRepository.logout();
    await _clearLocalSession();
    _sessionNotice = null;
    _errorMessage = null;
    _status = AuthStatus.unauthenticated;
    _isBusy = false;
    notifyListeners();
  }

  Future<void> _clearLocalSession() async {
    _group = null;
    _hasStoredSessionPendingRetry = false;
    _apiClient.setToken(null);
    await _storage.deleteToken();
  }
}
