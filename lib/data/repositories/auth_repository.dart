import '../../core/network/api_client.dart';
import '../models/staff_group.dart';

class AuthSessionResponse {
  final String token;
  final StaffGroup group;

  const AuthSessionResponse({required this.token, required this.group});
}

class AuthRepository {
  final ApiClient _api;

  AuthRepository(this._api);

  Future<AuthSessionResponse> login({
    required String username,
    required String password,
  }) async {
    final data = await _api.post(
      '/staff-app/auth/login/',
      body: {
        'username': username.trim(),
        'password': password,
      },
      handleUnauthorized: false,
    );
    final token = data['token']?.toString() ?? '';
    final groupMap = (data['group'] as Map<String, dynamic>?) ?? const {};
    return AuthSessionResponse(
      token: token,
      group: StaffGroup.fromJson(groupMap),
    );
  }

  Future<StaffGroup> fetchProfile() async {
    final data = await _api.get('/staff-app/auth/me/');
    final groupMap = (data['group'] as Map<String, dynamic>?) ?? const {};
    return StaffGroup.fromJson(groupMap);
  }

  Future<void> logout() async {
    try {
      await _api.post('/staff-app/auth/logout/', handleUnauthorized: false);
    } catch (_) {
      // Best-effort revocation; local token is always cleared.
    }
  }
}
