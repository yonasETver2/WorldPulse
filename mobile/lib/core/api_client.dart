
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'session_store.dart';

class ApiException implements Exception {
  ApiException(this.message, this.statusCode);

  final String message;
  final int statusCode;

  @override
  String toString() => message;
}

class ApiClient {
  ApiClient({http.Client? client, SessionStore? session})
      : _client = client ?? http.Client(),
        _session = session ?? SessionStore();

  final http.Client _client;
  final SessionStore _session;

  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue:
    'https://worldpulse-api-167c.onrender.com/api/v1',
  );

  // ---------------------------------------------------------------------------
  // PUBLIC REQUEST METHODS
  // ---------------------------------------------------------------------------

  Future<Map<String, dynamic>> get(
      String path, {
        Map<String, String>? query,
        bool auth = false,
      }) {
    return _request(
      'GET',
      path,
      query: query,
      auth: auth,
    );
  }

  Future<Map<String, dynamic>> post(
      String path, {
        Object? body,
        bool auth = false,
      }) {
    return _request(
      'POST',
      path,
      body: body,
      auth: auth,
    );
  }

  Future<Map<String, dynamic>> patch(
      String path, {
        Object? body,
        bool auth = false,
      }) {
    return _request(
      'PATCH',
      path,
      body: body,
      auth: auth,
    );
  }

  Future<Map<String, dynamic>> delete(
      String path, {
        bool auth = false,
      }) {
    return _request(
      'DELETE',
      path,
      auth: auth,
    );
  }

  // ---------------------------------------------------------------------------
  // URI BUILDER
  // ---------------------------------------------------------------------------

  Uri _buildUri(
      String path, {
        Map<String, String>? query,
      }) {
    final normalizedPath =
    path.startsWith('/') ? path : '/$path';

    final uri = Uri.parse('$baseUrl$normalizedPath');

    return uri.replace(
      queryParameters: query,
    );
  }

  // ---------------------------------------------------------------------------
  // REQUEST HEADERS
  // ---------------------------------------------------------------------------

  Future<Map<String, String>> _headers({
    bool auth = false,
  }) async {
    final headers = <String, String>{
      'Accept': 'application/json',
      'Content-Type': 'application/json',
    };

    if (auth) {
      final token = await _session.accessToken;

      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }
    }

    return headers;
  }

  // ---------------------------------------------------------------------------
  // JSON RESPONSE HANDLING
  // ---------------------------------------------------------------------------

  dynamic _decodeResponse(
      http.Response response,
      Uri uri,
      ) {
    if (response.body.trim().isEmpty) {
      if (response.statusCode >= 200 &&
          response.statusCode < 300) {
        return <String, dynamic>{};
      }

      throw ApiException(
        'The server returned an empty response. '
            'HTTP ${response.statusCode}. URL: $uri',
        response.statusCode,
      );
    }

    try {
      return jsonDecode(response.body);
    } on FormatException {
      final contentType =
          response.headers['content-type'] ?? 'unknown';

      final body = response.body.replaceAll(
        RegExp(r'\s+'),
        ' ',
      );

      final preview = body.substring(
        0,
        body.length > 300 ? 300 : body.length,
      );

      throw ApiException(
        'The server returned an invalid response. '
            'HTTP ${response.statusCode}. '
            'Content-Type: $contentType. '
            'URL: $uri. '
            'Response: $preview',
        response.statusCode,
      );
    }
  }

  Map<String, dynamic> _asMap(dynamic value) {
    if (value is Map<String, dynamic>) {
      return value;
    }

    if (value is Map) {
      return Map<String, dynamic>.from(value);
    }

    throw ApiException(
      'Unexpected JSON response format.',
      500,
    );
  }

  String _errorMessage(dynamic decoded) {
    if (decoded is Map) {
      final error = decoded['error'];

      if (error is Map && error['message'] != null) {
        return error['message'].toString();
      }

      if (decoded['message'] != null) {
        return decoded['message'].toString();
      }
    }

    return 'The request failed.';
  }

  // ---------------------------------------------------------------------------
  // GENERAL API REQUEST
  // ---------------------------------------------------------------------------

  Future<Map<String, dynamic>> _request(
      String method,
      String path, {
        Map<String, String>? query,
        Object? body,
        bool auth = false,
        bool retry = true,
      }) async {
    final uri = _buildUri(
      path,
      query: query,
    );

    final headers = await _headers(auth: auth);

    late http.Response response;

    try {
      switch (method) {
        case 'POST':
          response = await _client
              .post(
            uri,
            headers: headers,
            body: jsonEncode(body ?? {}),
          )
              .timeout(const Duration(seconds: 25));
          break;

        case 'PATCH':
          response = await _client
              .patch(
            uri,
            headers: headers,
            body: jsonEncode(body ?? {}),
          )
              .timeout(const Duration(seconds: 25));
          break;

        case 'DELETE':
          response = await _client
              .delete(
            uri,
            headers: headers,
          )
              .timeout(const Duration(seconds: 25));
          break;

        default:
          response = await _client
              .get(
            uri,
            headers: headers,
          )
              .timeout(const Duration(seconds: 25));
      }
    } catch (e) {
      throw ApiException(
        'Could not connect to the server. '
            'Check your internet connection. Details: $e',
        0,
      );
    }

    // -------------------------------------------------------------------------
    // TOKEN REFRESH
    // -------------------------------------------------------------------------

    if (response.statusCode == 401 &&
        auth &&
        retry) {
      final refreshToken = await _session.refreshToken;

      if (refreshToken != null &&
          refreshToken.isNotEmpty) {
        try {
          final refreshUri =
          Uri.parse('$baseUrl/auth/refresh');

          final refreshed = await _client
              .post(
            refreshUri,
            headers: headers,
            body: jsonEncode({
              'refreshToken': refreshToken,
            }),
          )
              .timeout(const Duration(seconds: 15));

          if (refreshed.statusCode == 200) {
            final decoded = _asMap(
              _decodeResponse(
                refreshed,
                refreshUri,
              ),
            );

            final data = _asMap(decoded['data']);

            final accessToken =
            data['accessToken'] as String?;

            final newRefreshToken =
            data['refreshToken'] as String?;

            if (accessToken != null &&
                newRefreshToken != null) {
              await _session.save(
                accessToken,
                newRefreshToken,
              );

              return _request(
                method,
                path,
                query: query,
                body: body,
                auth: auth,
                retry: false,
              );
            }
          }
        } catch (_) {
          // Clear invalid sessions below.
        }
      }

      await _session.clear();
    }

    // -------------------------------------------------------------------------
    // PROCESS RESPONSE
    // -------------------------------------------------------------------------

    final decoded = _decodeResponse(
      response,
      uri,
    );

    if (response.statusCode < 200 ||
        response.statusCode >= 300) {
      throw ApiException(
        _errorMessage(decoded),
        response.statusCode,
      );
    }

    final map = _asMap(decoded);

    if (map['data'] is Map) {
      return _asMap(map['data']);
    }

    return map;
  }

  // ---------------------------------------------------------------------------
  // LIST REQUEST
  // ---------------------------------------------------------------------------

  Future<List<Map<String, dynamic>>> getList(
      String path, {
        Map<String, String>? query,
        bool auth = false,
      }) async {
    final uri = _buildUri(
      path,
      query: query,
    );

    final headers = await _headers(
      auth: auth,
    );

    late http.Response response;

    try {
      response = await _client
          .get(
        uri,
        headers: headers,
      )
          .timeout(const Duration(seconds: 25));
    } catch (e) {
      throw ApiException(
        'Could not connect to the server. '
            'Check your internet connection. Details: $e',
        0,
      );
    }

    final decoded = _decodeResponse(
      response,
      uri,
    );

    if (response.statusCode < 200 ||
        response.statusCode >= 300) {
      throw ApiException(
        _errorMessage(decoded),
        response.statusCode,
      );
    }

    if (decoded is! Map) {
      throw ApiException(
        'The server returned an unexpected JSON structure.',
        response.statusCode,
      );
    }

    final map = Map<String, dynamic>.from(decoded);

    final data = map['data'];

    // Standard WorldPulse response:
    // {"data": [...], "meta": {...}}

    if (data is List) {
      return data
          .whereType<Map>()
          .map(
            (item) => Map<String, dynamic>.from(item),
      )
          .toList();
    }

    // Alternative nested response:
    // {"data": {"articles": [...]}}

    if (data is Map) {
      final nested = data['articles'] ??
          data['items'] ??
          data['results'];

      if (nested is List) {
        return nested
            .whereType<Map>()
            .map(
              (item) => Map<String, dynamic>.from(item),
        )
            .toList();
      }
    }

    // Alternative response:
    // {"articles": [...]}

    final articles = map['articles'] ??
        map['items'] ??
        map['results'];

    if (articles is List) {
      return articles
          .whereType<Map>()
          .map(
            (item) => Map<String, dynamic>.from(item),
      )
          .toList();
    }

    throw ApiException(
      'The server response does not contain an article list. '
          'URL: $uri',
      response.statusCode,
    );
  }
}
