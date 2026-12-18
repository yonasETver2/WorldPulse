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
  static const baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://worldpulse-api-167c.onrender.com/api',
  );

  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, String>? query,
    bool auth = false,
  }) => _request('GET', path, query: query, auth: auth);

  Future<Map<String, dynamic>> post(
    String path, {
    Object? body,
    bool auth = false,
  }) => _request('POST', path, body: body, auth: auth);

  Future<Map<String, dynamic>> patch(
    String path, {
    Object? body,
    bool auth = false,
  }) => _request('PATCH', path, body: body, auth: auth);

  Future<Map<String, dynamic>> delete(String path, {bool auth = false}) =>
      _request('DELETE', path, auth: auth);

  Future<Map<String, dynamic>> _request(
    String method,
    String path, {
    Map<String, String>? query,
    Object? body,
    bool auth = false,
    bool retry = true,
  }) async {
    final uri = Uri.parse('$baseUrl$path').replace(queryParameters: query);
    final headers = {
      'Accept': 'application/json',
      'Content-Type': 'application/json',
    };
    if (auth) {
      final token = await _session.accessToken;
      if (token != null) headers['Authorization'] = 'Bearer $token';
    }
    http.Response response;
    try {
      switch (method) {
        case 'POST':
          response = await _client
              .post(uri, headers: headers, body: jsonEncode(body ?? {}))
              .timeout(const Duration(seconds: 20));
          break;
        case 'PATCH':
          response = await _client
              .patch(uri, headers: headers, body: jsonEncode(body ?? {}))
              .timeout(const Duration(seconds: 20));
          break;
        case 'DELETE':
          response = await _client
              .delete(uri, headers: headers)
              .timeout(const Duration(seconds: 20));
          break;
        default:
          response = await _client
              .get(uri, headers: headers)
              .timeout(const Duration(seconds: 20));
      }
    } catch (e) {
      throw ApiException(
        'Could not connect. Check your internet connection.',
        0,
      );
    }
    if (response.statusCode == 401 && auth && retry) {
      final refresh = await _session.refreshToken;
      if (refresh != null) {
        try {
          final refreshed = await _client
              .post(
                Uri.parse('$baseUrl/auth/refresh'),
                headers: headers,
                body: jsonEncode({'refreshToken': refresh}),
              )
              .timeout(const Duration(seconds: 15));
          if (refreshed.statusCode == 200) {
            final data =
                (jsonDecode(refreshed.body) as Map<String, dynamic>)['data']
                    as Map<String, dynamic>;
            await _session.save(
              data['accessToken'] as String,
              data['refreshToken'] as String,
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
        } catch (_) {}
      }
      await _session.clear();
    }
    final decoded = response.body.isEmpty
        ? <String, dynamic>{}
        : jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final error = decoded['error'] as Map<String, dynamic>?;
      throw ApiException(
        error?['message'] as String? ?? 'Request failed.',
        response.statusCode,
      );
    }
    return decoded['data'] is Map<String, dynamic>
        ? decoded['data'] as Map<String, dynamic>
        : decoded;
  }


  Future<List<Map<String, dynamic>>> getList(
      String path, {
        Map<String, String>? query,
        bool auth = false,
      }) async {
    final uri = Uri.parse('$baseUrl$path').replace(
      queryParameters: query,
    );

    final headers = <String, String>{
      'Accept': 'application/json',
    };

    if (auth) {
      final token = await _session.accessToken;
      if (token != null) {
        headers['Authorization'] = 'Bearer $token';
      }
    }

    http.Response response;

    try {
      response = await _client
          .get(uri, headers: headers)
          .timeout(const Duration(seconds: 25));
    } on Exception {
      throw ApiException(
        'Could not connect to the server. Check your internet connection.',
        0,
      );
    }

    dynamic decoded;

    try {
      decoded = jsonDecode(response.body);
    } on FormatException {
      throw ApiException(
        'The server returned an invalid response.',
        response.statusCode,
      );
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      final message = decoded is Map
          ? (decoded['error'] is Map
          ? decoded['error']['message']
          : decoded['message'])
          : null;

      throw ApiException(
        message?.toString() ?? 'Request failed.',
        response.statusCode,
      );
    }

    if (decoded is! Map<String, dynamic>) {
      throw ApiException(
        'Unexpected response format from the server.',
        response.statusCode,
      );
    }

    final data = decoded['data'];

    // Standard response: {"data": [...]}
    if (data is List) {
      return data
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
    }

    // Alternative response: {"data": {"articles": [...]}}
    if (data is Map) {
      final nested = data['articles'] ??
          data['items'] ??
          data['results'];

      if (nested is List) {
        return nested
            .whereType<Map>()
            .map((item) => Map<String, dynamic>.from(item))
            .toList();
      }
    }

    // Alternative response: {"articles": [...]}
    final articles = decoded['articles'] ??
        decoded['items'] ??
        decoded['results'];

    if (articles is List) {
      return articles
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
    }

    throw ApiException(
      'The server response does not contain an article list.',
      response.statusCode,
    );
  }

}
