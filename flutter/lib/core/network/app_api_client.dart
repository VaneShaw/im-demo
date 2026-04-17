import 'dart:convert';
import 'dart:io';

class AppApiException implements Exception {
  const AppApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() {
    final code = statusCode;
    if (code == null) {
      return 'AppApiException($message)';
    }
    return 'AppApiException($code, $message)';
  }
}

class AppApiClient {
  AppApiClient({
    required String baseUrl,
    required String accessToken,
    HttpClient? httpClient,
  }) : _baseUrl = _normalizeBaseUrl(baseUrl),
       _accessToken = accessToken.trim(),
       _httpClient = httpClient ?? HttpClient();

  final String _baseUrl;
  final String _accessToken;
  final HttpClient _httpClient;

  Future<dynamic> get(String path, {Map<String, Object?>? queryParameters}) {
    return _request(
      method: 'GET',
      path: path,
      queryParameters: queryParameters,
    );
  }

  Future<dynamic> post(String path, {Object? body}) {
    return _request(method: 'POST', path: path, body: body);
  }

  Future<dynamic> _request({
    required String method,
    required String path,
    Map<String, Object?>? queryParameters,
    Object? body,
  }) async {
    final uri = _buildUri(path, queryParameters: queryParameters);
    final request = await _httpClient.openUrl(method, uri);
    request.headers.set(HttpHeaders.acceptHeader, 'application/json');
    if (_accessToken.isNotEmpty) {
      request.headers.set(
        HttpHeaders.authorizationHeader,
        'Bearer $_accessToken',
      );
    }

    if (body != null) {
      request.headers.set(HttpHeaders.contentTypeHeader, 'application/json');
      request.add(utf8.encode(jsonEncode(body)));
    }

    final response = await request.close();
    final payload = await utf8.decoder.bind(response).join();
    final decoded = _decodeResponse(payload);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw AppApiException(
        _extractMessage(decoded) ?? 'Request failed',
        statusCode: response.statusCode,
      );
    }

    if (decoded is! Map<String, dynamic>) {
      throw const AppApiException('Malformed response body');
    }

    final code = decoded['code'];
    if (code is num && code.toInt() != 0) {
      throw AppApiException(
        _extractMessage(decoded) ?? 'Business error',
        statusCode: response.statusCode,
      );
    }

    return decoded['data'];
  }

  Uri _buildUri(String path, {Map<String, Object?>? queryParameters}) {
    final normalizedPath = path.startsWith('/') ? path : '/$path';
    final uri = Uri.parse('$_baseUrl$normalizedPath');
    final normalizedQuery = <String, String>{};
    if (queryParameters != null) {
      for (final entry in queryParameters.entries) {
        final value = entry.value;
        if (value == null) {
          continue;
        }
        normalizedQuery[entry.key] = value.toString();
      }
    }
    return normalizedQuery.isEmpty
        ? uri
        : uri.replace(queryParameters: normalizedQuery);
  }

  Object? _decodeResponse(String value) {
    if (value.trim().isEmpty) {
      return null;
    }

    try {
      return jsonDecode(value);
    } on FormatException {
      return null;
    }
  }

  String? _extractMessage(Object? decoded) {
    if (decoded case {'message': final String message}) {
      final normalized = message.trim();
      if (normalized.isNotEmpty) {
        return normalized;
      }
    }
    return null;
  }

  static String _normalizeBaseUrl(String value) {
    if (value.endsWith('/')) {
      return value.substring(0, value.length - 1);
    }
    return value;
  }
}
