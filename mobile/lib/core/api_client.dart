
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'session_store.dart';

// -----------------------------------------------------------------------------
// API EXCEPTION
// -----------------------------------------------------------------------------

class ApiException implements Exception {
  ApiException(this.message, this.statusCode);

  final String message;
  final int statusCode;

  @override
  String toString() => message;
}

// -----------------------------------------------------------------------------
// API CLIENT
// -----------------------------------------------------------------------------

class ApiClient {
  ApiClient({
    http.Client? client,
    SessionStore? session,
  })  : _client = client ?? http.Client(),
        _session = session ?? SessionStore();

  final http.Client _client;
  final SessionStore _session;

  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue:
    'https://worldpulse-api-167c.onrender.com/api/v1',
  );

  // ---------------------------------------------------------------------------
  // PUBLIC METHODS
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
  // URL BUILDER
  // ---------------------------------------------------------------------------

  Uri _buildUri(
      String path, {
        Map<String, String>? query,
      }) {
    final normalizedPath = path.startsWith('/')
        ? path
        : '/$path';

    final uri = Uri.parse('$baseUrl$normalizedPath');

    return uri.replace(
      queryParameters: query,
    );
  }

  // ---------------------------------------------------------------------------
  // RESPONSE DECODER
  // ---------------------------------------------------------------------------

  Map<String, dynamic> _decodeObject(
      String body,
      int statusCode,
      ) {
    if (body.isEmpty) {
      throw ApiException(
        'The server returned an empty response.',
        statusCode,
      );
    }

    dynamic decoded;

    try {
      decoded = jsonDecode(body);
    } catch (e) {
      debugPrint('[API] JSON decoding failed: $e');

      throw ApiException(
        'The server returned an invalid JSON response.',
        statusCode,
      );
    }

    if (decoded is! Map) {
      throw ApiException(
        'The server returned an unexpected response format.',
        statusCode,
      );
    }

    return Map<String, dynamic>.from(decoded);
  }

  // ---------------------------------------------------------------------------
  // GENERAL REQUEST HANDLER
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

    debugPrint('');
    debugPrint('========== WORLDPULSE API ==========');
    debugPrint('[API] METHOD: $method');
    debugPrint('[API] URL: $uri');

    http.Response response;

    try {
      switch (method) {
        case 'POST':
          response = await _client
              .post(
            uri,
            headers: headers,
            body: jsonEncode(body ?? {}),
          )
              .timeout(const Duration(seconds: 30));
          break;

        case 'PATCH':
          response = await _client
              .patch(
            uri,
            headers: headers,
            body: jsonEncode(body ?? {}),
          )
              .timeout(const Duration(seconds: 30));
          break;

        case 'DELETE':
          response = await _client
              .delete(
            uri,
            headers: headers,
          )
              .timeout(const Duration(seconds: 30));
          break;

        default:
          response = await _client
              .get(
            uri,
            headers: headers,
          )
              .timeout(const Duration(seconds: 30));
      }
    } catch (e) {
      debugPrint('[API] CONNECTION ERROR: $e');
      debugPrint('====================================');

      throw ApiException(
        'Could not connect to WorldPulse API. '
            'Check your internet connection and API URL.',
        0,
      );
    }

    debugPrint('[API] STATUS: ${response.statusCode}');
    debugPrint('[API] RESPONSE: ${response.body}');

    // -------------------------------------------------------------------------
    // TOKEN REFRESH
    // -------------------------------------------------------------------------

    if (response.statusCode == 401 && auth && retry) {
      debugPrint('[API] Access token expired. Trying refresh...');

      final refresh = await _session.refreshToken;

      if (refresh != null && refresh.isNotEmpty) {
        try {
          final refreshUri = Uri.parse(
            '$baseUrl/auth/refresh',
          );

          final refreshed = await _client
              .post(
            refreshUri,
            headers: headers,
            body: jsonEncode({
              'refreshToken': refresh,
            }),
          )
              .timeout(const Duration(seconds: 15));

          debugPrint(
            '[API] REFRESH STATUS: ${refreshed.statusCode}',
          );

          if (refreshed.statusCode == 200) {
            final data = _decodeObject(
              refreshed.body,
              refreshed.statusCode,
            );

            final payload = data['data'];

            if (payload is Map<String, dynamic>) {
              final accessToken =
              payload['accessToken']?.toString();

              final refreshToken =
              payload['refreshToken']?.toString();

              if (accessToken != null &&
                  refreshToken != null) {
                await _session.save(
                  accessToken,
                  refreshToken,
                );

                debugPrint('[API] Token refresh successful.');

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
          }
        } catch (e) {
          debugPrint('[API] Token refresh failed: $e');
        }
      }

      await _session.clear();
    }

    // -------------------------------------------------------------------------
    // DECODE RESPONSE
    // -------------------------------------------------------------------------

    final decoded = _decodeObject(
      response.body,
      response.statusCode,
    );

    if (response.statusCode < 200 ||
        response.statusCode >= 300) {
      final error = decoded['error'];

      final message = error is Map
          ? error['message']?.toString()
          : null;

      debugPrint('[API] REQUEST FAILED: $message');
      debugPrint('====================================');

      throw ApiException(
        message ?? 'Request failed.',
        response.statusCode,
      );
    }

    debugPrint('[API] REQUEST SUCCESS');
    debugPrint('====================================');

    final data = decoded['data'];

    if (data is Map) {
      return Map<String, dynamic>.from(data);
    }

    return decoded;
  }

  // ---------------------------------------------------------------------------
  // LIST REQUEST HANDLER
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

    final headers = <String, String>{
      'Accept': 'application/json',
    };

    if (auth) {
      final token = await _session.accessToken;

      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }
    }

    debugPrint('');
    debugPrint('========== WORLDPULSE API ==========');
    debugPrint('[API] METHOD: GET');
    debugPrint('[API] URL: $uri');

    try {
      final response = await _client
          .get(
        uri,
        headers: headers,
      )
          .timeout(const Duration(seconds: 30));

      debugPrint('[API] STATUS: ${response.statusCode}');
      debugPrint('[API] RESPONSE: ${response.body}');

      final decoded = _decodeObject(
        response.body,
        response.statusCode,
      );

      if (response.statusCode < 200 ||
          response.statusCode >= 300) {
        final error = decoded['error'];

        final message = error is Map
            ? error['message']?.toString()
            : null;

        throw ApiException(
          message ?? 'Request failed.',
          response.statusCode,
        );
      }

      final data = decoded['data'];

      if (data == null) {
        debugPrint('[API] Response contains no data field.');
        return [];
      }

      if (data is! List) {
        throw ApiException(
          'The server returned an unexpected list response.',
          response.statusCode,
        );
      }

      final result = <Map<String, dynamic>>[];

      for (final item in data) {
        if (item is! Map) {
          throw ApiException(
            'The server returned an invalid item in the list.',
            response.statusCode,
          );
        }

        result.add(
          Map<String, dynamic>.from(item),
        );
      }

      debugPrint('[API] ITEMS RECEIVED: ${result.length}');
      debugPrint('[API] REQUEST SUCCESS');
      debugPrint('====================================');

      return result;
    } on ApiException catch (e) {
      debugPrint('[API] ERROR: ${e.message}');
      debugPrint('[API] STATUS: ${e.statusCode}');
      debugPrint('====================================');

      rethrow;
    } catch (e) {
      debugPrint('[API] CONNECTION ERROR: $e');
      debugPrint('====================================');

      throw ApiException(
        'Could not connect to WorldPulse API. '
            'Check your internet connection and API URL.',
        0,
      );
    }
  }
}
