/// Typed API exception with human-readable messages for festival staff.
class ApiException implements Exception {
  final String message;
  final int? statusCode;
  final String? code;
  final bool isNetworkError;
  final bool isUnauthorized;
  final Map<String, dynamic>? data;

  const ApiException({
    required this.message,
    this.statusCode,
    this.code,
    this.isNetworkError = false,
    this.isUnauthorized = false,
    this.data,
  });

  @override
  String toString() => message;

  static String extractErrorMessage(
    dynamic body, {
    String fallback = 'Request failed. Please try again.',
  }) {
    if (body is Map<String, dynamic>) {
      for (final key in ['detail', 'message', 'error']) {
        final val = body[key];
        if (val is String && val.trim().isNotEmpty) {
          return val.trim();
        }
        if (val is List && val.isNotEmpty) {
          return val.map((e) => e.toString()).join(' ');
        }
      }
      final parts = <String>[];
      for (final entry in body.entries) {
        if (entry.key == 'success' || entry.key == 'status') continue;
        final val = entry.value;
        if (val is List && val.isNotEmpty) {
          parts.add(val.map((e) => e.toString()).join(' '));
        } else if (val is String && val.trim().isNotEmpty) {
          parts.add(val.trim());
        }
      }
      if (parts.isNotEmpty) {
        return parts.join(' ');
      }
    } else if (body is String && body.trim().isNotEmpty) {
      return body.trim();
    }
    return fallback;
  }
}
