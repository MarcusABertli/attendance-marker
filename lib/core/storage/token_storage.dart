import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Abstraction for secure token & server configuration storage.
abstract class TokenStorage {
  Future<String?> readToken();
  Future<void> writeToken(String token);
  Future<void> deleteToken();

  Future<String?> readBaseUrl();
  Future<void> writeBaseUrl(String baseUrl);

  Future<String?> readThemeMode();
  Future<void> writeThemeMode(String mode);
}

class SecureTokenStorage implements TokenStorage {
  static const _tokenKey = 'vb27_staff_group_token';
  static const _baseUrlKey = 'vb27_staff_api_base_url';
  static const _themeModeKey = 'vb27_staff_theme_mode';

  final FlutterSecureStorage _storage;

  SecureTokenStorage({FlutterSecureStorage? storage})
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(encryptedSharedPreferences: true),
            );

  @override
  Future<String?> readToken() => _storage.read(key: _tokenKey);

  @override
  Future<void> writeToken(String token) =>
      _storage.write(key: _tokenKey, value: token);

  @override
  Future<void> deleteToken() => _storage.delete(key: _tokenKey);

  @override
  Future<String?> readBaseUrl() => _storage.read(key: _baseUrlKey);

  @override
  Future<void> writeBaseUrl(String baseUrl) =>
      _storage.write(key: _baseUrlKey, value: baseUrl);

  @override
  Future<String?> readThemeMode() => _storage.read(key: _themeModeKey);

  @override
  Future<void> writeThemeMode(String mode) =>
      _storage.write(key: _themeModeKey, value: mode);
}
