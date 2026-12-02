import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../services/auth_storage.dart';

/// Custom exception for token-related errors
class TokenException implements Exception {
  final String message;
  const TokenException(this.message);

  @override
  String toString() => 'TokenException: $message';
}

/// Custom exception for HTTP errors
class HttpException implements Exception {
  final String message;
  final int? statusCode;
  final Map<String, dynamic>? body;

  const HttpException(this.message, {this.statusCode, this.body});

  @override
  String toString() => 'HttpException: $message (status: $statusCode)';
}

/// Cliente HTTP base com autenticação Bearer automática.
///
/// Pode ser configurado via parâmetros opcionais no construtor:
/// - [baseUrl]: URL base da API. Se não informado, usa a variável de ambiente
///   `API_BASE_URL` definida via `--dart-define`. Caso a variável também não
///   esteja definida, usa o endereço local de desenvolvimento como fallback.
/// - [authStorage]: responsável por ler o token salvo. Se não informado,
///   cria uma instância padrão — útil para injetar um mock nos testes.
/// - [client]: cliente HTTP do pacote `http`. Se não informado, cria uma
///   instância padrão — útil para injetar um mock nos testes.
class HttpClient {
  HttpClient({String? baseUrl, AuthStorage? authStorage, http.Client? client})
    : _baseUrl = baseUrl ?? defaultBaseUrl,
      _authStorage = authStorage ?? AuthStorage(),
      _client = client ?? http.Client();

  static const String defaultBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://192.168.15.133:8080',
  );

  static const Duration _timeout = Duration(seconds: 15);

  final String _baseUrl;
  final AuthStorage _authStorage;
  final http.Client _client;

  Uri _buildUri(String path) {
    final normalizedPath = path.startsWith('/') ? path : '/$path';
    return Uri.parse('$_baseUrl$normalizedPath');
  }

  Map<String, String> _sanitizeHeaders(Map<String, String> headers) {
    final safe = Map<String, String>.from(headers);
    if (safe.containsKey('Authorization')) {
      safe['Authorization'] = 'Bearer ***';
    }
    return safe;
  }

  /// Returns headers with automatic Bearer token injection
  Future<Map<String, String>> getHeaders({bool requireAuth = true}) async {
    final headers = {'Content-Type': 'application/json'};

    if (requireAuth) {
      final token = await _authStorage.getToken();
      if (token == null || token.isEmpty) {
        throw const TokenException(
          'Token nao encontrado. Faca login novamente.',
        );
      }
      headers['Authorization'] = 'Bearer $token';
    }

    return headers;
  }

  Future<http.Response> get(String path, {bool requireAuth = true}) =>
      _send('GET', path, requireAuth: requireAuth);

  Future<http.Response> post(
    String path, {
    Map<String, dynamic>? body,
    bool requireAuth = true,
  }) => _send('POST', path, body: body, requireAuth: requireAuth);

  Future<http.Response> put(
    String path, {
    Map<String, dynamic>? body,
    bool requireAuth = true,
  }) => _send('PUT', path, body: body, requireAuth: requireAuth);

  Future<http.Response> patch(
    String path, {
    Map<String, dynamic>? body,
    bool requireAuth = true,
  }) => _send('PATCH', path, body: body, requireAuth: requireAuth);

  Future<http.Response> delete(String path, {bool requireAuth = true}) =>
      _send('DELETE', path, requireAuth: requireAuth);

  Future<http.Response> _send(
    String method,
    String path, {
    Map<String, dynamic>? body,
    bool requireAuth = true,
  }) async {
    try {
      final headers = await getHeaders(requireAuth: requireAuth);
      final url = _buildUri(path);
      final encodedBody = body != null ? jsonEncode(body) : null;

      if (kDebugMode) {
        debugPrint('=== HTTP $method ===');
        debugPrint('URL: $url');
        debugPrint('HEADERS: ${_sanitizeHeaders(headers)}');
        if (encodedBody != null) debugPrint('BODY: $encodedBody');
      }

      final Future<http.Response> request;
      switch (method) {
        case 'GET':
          request = _client.get(url, headers: headers);
        case 'POST':
          request = _client.post(url, headers: headers, body: encodedBody);
        case 'PUT':
          request = _client.put(url, headers: headers, body: encodedBody);
        case 'PATCH':
          request = _client.patch(url, headers: headers, body: encodedBody);
        case 'DELETE':
          request = _client.delete(url, headers: headers);
        default:
          throw ArgumentError('Metodo HTTP nao suportado: $method');
      }

      final response = await request.timeout(_timeout);

      if (kDebugMode) {
        debugPrint('STATUS: ${response.statusCode}');
        debugPrint('BODY: ${response.body}');
      }

      _handleError(response);
      return response;
    } on TokenException {
      rethrow;
    } on HttpException {
      rethrow;
    } on TimeoutException {
      throw const HttpException('Tempo de conexao esgotado. Tente novamente.');
    } on SocketException {
      throw const HttpException(
        'Sem conexao com a internet. Verifique sua rede.',
      );
    } catch (e) {
      if (kDebugMode) {
        debugPrint('=== HTTP $method ERROR ===');
        debugPrint('Error: $e');
      }
      throw const HttpException('Erro inesperado. Tente novamente.');
    }
  }

  /// Handles HTTP errors, including token expiration/invalid token
  void _handleError(http.Response response) {
    final statusCode = response.statusCode;

    if (statusCode == 401) {
      final body = _tryDecodeBody(response.body);
      final message =
          body['error']?.toString() ??
          body['message']?.toString() ??
          'Token expirado ou invalido. Faca login novamente.';
      throw TokenException(message);
    }

    if (statusCode == 403) {
      throw const TokenException('Acesso negado. Token invalido ou revogado.');
    }

    if (statusCode >= 500) {
      throw HttpException(
        'Erro no servidor. Tente novamente mais tarde.',
        statusCode: statusCode,
        body: _tryDecodeBody(response.body),
      );
    }

    if (statusCode >= 400) {
      final body = _tryDecodeBody(response.body);
      // O backend (GlobalExceptionHandler) sempre responde {"error": "..."}
      // em vez de {"message": "..."} — "message" fica só como fallback caso
      // algum endpoint mais antigo ainda use esse formato.
      final message =
          body['error']?.toString() ??
          body['message']?.toString() ??
          'Erro na requisicao ($statusCode)';
      throw HttpException(message, statusCode: statusCode, body: body);
    }
  }

  Map<String, dynamic> _tryDecodeBody(String body) {
    try {
      return jsonDecode(body) as Map<String, dynamic>;
    } catch (_) {
      return {};
    }
  }

  /// Dispose the HTTP client
  void dispose() {
    _client.close();
  }
}
