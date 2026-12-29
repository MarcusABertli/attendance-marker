import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Abstraction for secure token & server configuration storage.
abstract class TokenStorage {
  Future<String?> readToken();
  Future<void> writeToken(String token);
  Future<void> deleteToken();

  Future<String?> readThemeMode();
  Future<void> writeThemeMode(String mode);
}

class SecureTokenStorage implements TokenStorage {
  static const _tokenKey = 'vb27_staff_group_token';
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
  Future<String?> readThemeMode() => _storage.read(key: _themeModeKey);

  @override
  Future<void> writeThemeMode(String mode) =>
      _storage.write(key: _themeModeKey, value: mode);
}
