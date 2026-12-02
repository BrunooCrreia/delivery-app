import 'dart:convert';

import 'package:transdelivery/services/auth_storage.dart';
import 'package:transdelivery/utils/http_client.dart';

/// Dados de perfil do usuário autenticado.
///
/// Usa GET /auth/me (contrato novo, ver docs/PROMPT_API.md). Enquanto a API
/// não tiver essa rota, cai no GET /auth/users/{id} que já existe.
class PerfilService {
  PerfilService({HttpClient? httpClient, AuthStorage? authStorage})
    : _httpClient = httpClient ?? HttpClient(),
      _authStorage = authStorage ?? AuthStorage();

  final HttpClient _httpClient;
  final AuthStorage _authStorage;

  Future<Map<String, dynamic>> getPerfil() async {
    try {
      final r = await _httpClient.get('/auth/me');
      return jsonDecode(r.body) as Map<String, dynamic>;
    } on TokenException {
      rethrow;
    } on HttpException {
      final id = await _authStorage.getUserId();
      if (id == null) rethrow;
      final r = await _httpClient.get('/auth/users/$id');
      return jsonDecode(r.body) as Map<String, dynamic>;
    }
  }

  /// PUT /auth/me — atualização parcial: só os campos enviados mudam.
  Future<Map<String, dynamic>> atualizarPerfil(
    Map<String, dynamic> campos,
  ) async {
    try {
      final r = await _httpClient.put('/auth/me', body: campos);
      final data = jsonDecode(r.body) as Map<String, dynamic>;
      final nome = data['nome'] as String?;
      if (nome != null && nome.isNotEmpty) {
        await _authStorage.saveUserData(nome: nome);
      }
      return data;
    } on HttpException catch (e) {
      if (e.statusCode == 405 ||
          e.statusCode == 404 ||
          (e.body?['error']?.toString().contains('No static resource') ??
              false) ||
          (e.body?['error']?.toString().contains('not supported') ?? false)) {
        throw const HttpException(
          'Edição de perfil ainda não está disponível no servidor.',
        );
      }
      rethrow;
    }
  }
}
