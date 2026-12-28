/// Environment and default API configuration for VIBRANZA Staff App.
class AppConfig {
  AppConfig._();

  static const String appTitle = 'VIBRANZA // 27 Staff';

  /// Central API configuration injected at build/run time via:
  /// `--dart-define=API_BASE_URL=https://your-production-domain/api/`
  /// or configured at runtime from the Server URL dialog on the Login screen.
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: '',
  );

  /// Alias kept for callers referencing the configured build-time URL.
  static String get defaultApiBaseUrl => apiBaseUrl;

  static const Duration requestTimeout = Duration(seconds: 20);

  static bool _looksLocalHost(String value) {
    final host = (Uri.tryParse('http://$value')?.host ?? value).toLowerCase();
    if (host == 'localhost') return true;
    final octets = host.split('.');
    if (octets.length == 4) {
      final a = int.tryParse(octets[0]);
      final b = int.tryParse(octets[1]);
      if (a == 127 || a == 10) return true;
      if (a == 192 && b == 168) return true;
      if (a == 172 && b != null && b >= 16 && b <= 31) return true;
    }
    return false;
  }

  static String normalizeBaseUrl(String raw) {
    var trimmed = raw.trim();
    if (trimmed.isEmpty) {
      return apiBaseUrl.trim().isEmpty ? '' : normalizeBaseUrl(apiBaseUrl);
    }
    if (!trimmed.startsWith('http://') && !trimmed.startsWith('https://')) {
      final scheme = _looksLocalHost(trimmed) ? 'http://' : 'https://';
      trimmed = '$scheme$trimmed';
    }
    while (trimmed.endsWith('/')) {
      trimmed = trimmed.substring(0, trimmed.length - 1);
    }
    if (!trimmed.endsWith('/api')) {
      trimmed = '$trimmed/api';
    }
    return trimmed;
  }
}
