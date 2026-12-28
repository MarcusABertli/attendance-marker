import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../config/app_config.dart';
import 'api_exception.dart';

/// Shared HTTP client for Django REST API communication with Bearer auth and
/// unified error/timeout/offline handling.
class ApiClient {
  final http.Client _httpClient;
  String _baseUrl;
  String? _token;
  VoidCallback? onUnauthorized;

  ApiClient({
    http.Client? httpClient,
    String? baseUrl,
    this.onUnauthorized,
  })  : _httpClient = httpClient ?? http.Client(),
        _baseUrl = AppConfig.normalizeBaseUrl(
          baseUrl ?? AppConfig.apiBaseUrl,
        );

  String get baseUrl => _baseUrl;
  String? get token => _token;

  void setBaseUrl(String url) {
    _baseUrl = AppConfig.normalizeBaseUrl(url);
  }

  void setToken(String? token) {
    _token = (token != null && token.trim().isNotEmpty) ? token.trim() : null;
  }

  Uri _buildUri(String path, [Map<String, String>? queryParams]) {
    final cleanPath = path.startsWith('/') ? path : '/$path';
    final uri = Uri.parse('$_baseUrl$cleanPath');
    if (queryParams != null && queryParams.isNotEmpty) {
      return uri.replace(queryParameters: queryParams);
    }
    return uri;
  }

  Map<String, String> _headers({bool includeJson = true}) {
    final headers = <String, String>{
      'Accept': 'application/json',
    };
    if (includeJson) {
      headers['Content-Type'] = 'application/json';
    }
    if (_token != null && _token!.isNotEmpty) {
      headers['Authorization'] = 'Bearer $_token';
    }
    return headers;
  }

  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, String>? queryParams,
  }) async {
    return _send(() => _httpClient.get(
          _buildUri(path, queryParams),
          headers: _headers(includeJson: false),
        ));
  }

  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, dynamic>? body,
    bool handleUnauthorized = true,
  }) async {
    return _send(
      () => _httpClient.post(
        _buildUri(path),
        headers: _headers(),
        body: jsonEncode(body ?? const <String, dynamic>{}),
      ),
      handleUnauthorized: handleUnauthorized,
    );
  }

  Future<Map<String, dynamic>> _send(
    Future<http.Response> Function() requestFn, {
    bool handleUnauthorized = true,
  }) async {
    if (_baseUrl.trim().isEmpty) {
      throw const ApiException(
        message:
            'Backend Server URL is not configured. Tap the settings icon to set your API URL or build with --dart-define=API_BASE_URL=...',
        isNetworkError: true,
      );
    }
    http.Response response;
    try {
      response = await requestFn().timeout(AppConfig.requestTimeout);
    } on TimeoutException {
      throw const ApiException(
        message: 'Server took too long to respond. Check your connection and try again.',
        isNetworkError: true,
      );
    } on SocketException {
      throw const ApiException(
        message: 'Cannot connect to the VIBRANZA server. Check Wi-Fi/mobile data and Server URL.',
        isNetworkError: true,
      );
    } on http.ClientException {
      throw const ApiException(
        message: 'Network error while contacting server. Check your connection and try again.',
        isNetworkError: true,
      );
    }

    Map<String, dynamic> decoded = const <String, dynamic>{};
    if (response.bodyBytes.isNotEmpty) {
      try {
        final rawBody = utf8.decode(response.bodyBytes, allowMalformed: true);
        final raw = jsonDecode(rawBody);
        if (raw is Map<String, dynamic>) {
          decoded = raw;
        }
      } catch (_) {
        // Non-JSON response body (e.g. proxy 502 HTML)
      }
    }

    if (response.statusCode == 401) {
      if (handleUnauthorized) {
        onUnauthorized?.call();
      }
      throw ApiException(
        message: ApiException.extractErrorMessage(
          decoded,
          fallback: 'Session expired or invalid credentials. Please sign in again.',
        ),
        statusCode: 401,
        isUnauthorized: true,
        data: decoded,
      );
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return decoded;
    }

    throw ApiException(
      message: ApiException.extractErrorMessage(
        decoded,
        fallback: _fallbackForStatus(response.statusCode),
      ),
      statusCode: response.statusCode,
      code: decoded['reason']?.toString() ?? decoded['status']?.toString(),
      data: decoded,
    );
  }

  String _fallbackForStatus(int code) {
    if (code == 403) return 'You do not have permission for this action.';
    if (code == 404) return 'Requested record was not found.';
    if (code == 409) return 'Action already completed earlier.';
    if (code == 429) return 'Too many attempts. Please wait a moment and try again.';
    if (code >= 500) return 'Server error occurred. Please try again or contact admin.';
    return 'Request failed ($code).';
  }
}
