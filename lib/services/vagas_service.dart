import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:transdelivery/core/entities/vagas_entity.dart';
import 'package:transdelivery/core/models/vagas_model.dart';
import 'package:transdelivery/utils/http_client.dart';

class VagasService {
  VagasService({HttpClient? httpClient})
    : _httpClient = httpClient ?? HttpClient();

  final HttpClient _httpClient;

  Future<List<VagaEntity>> getVagas() async {
    try {
      final response = await _httpClient.get('/vagas');
      final data = jsonDecode(response.body) as dynamic;

      List<dynamic> jsonList;
      if (data is List) {
        jsonList = data;
      } else if (data is Map<String, dynamic>) {
        jsonList = data['vagas'] as List? ?? data['data'] as List? ?? [];
      } else {
        jsonList = [];
      }

      if (kDebugMode) {
        debugPrint('=== GET VAGAS ===');
        debugPrint('Total vagas encontradas: ${jsonList.length}');
      }

      return jsonList
          .map((json) => VagaModel.fromJson(json as Map<String, dynamic>))
          .toList();
    } on TokenException {
      rethrow;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('=== GET VAGAS ERROR ===');
        debugPrint('Error: $e');
      }
      rethrow;
    }
  }

  Future<VagaEntity> getVagaById(int id) async {
    try {
      final response = await _httpClient.get('/vagas/$id');
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      return VagaModel.fromJson(data);
    } on TokenException {
      rethrow;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('=== GET VAGA BY ID ERROR ===');
        debugPrint('Error: $e');
      }
      rethrow;
    }
  }

  // ── CRUD do restaurante ("Minhas Vagas") ──────────────────────────────────
  //
  // latitude/longitude não são enviadas em nenhum desses métodos: o backend
  // sempre usa o endereço já cadastrado do restaurante autenticado (via
  // JWT), então o app nunca precisa (e não tem como) informar onde a vaga
  // fica.

  /// GET /vagas/minhas — todas as vagas (qualquer status) do restaurante
  /// autenticado.
  Future<List<VagaEntity>> getMinhasVagas() async {
    try {
      final response = await _httpClient.get('/vagas/minhas');
      final jsonList = jsonDecode(response.body) as List<dynamic>;
      return jsonList
          .map((json) => VagaModel.fromJson(json as Map<String, dynamic>))
          .toList();
    } on TokenException {
      rethrow;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('=== GET MINHAS VAGAS ERROR ===');
        debugPrint('Error: $e');
      }
      rethrow;
    }
  }

  /// POST /vagas — cria uma vaga para o restaurante autenticado.
  Future<VagaEntity> createVaga({
    required String descricao,
    required double valor,
    required DateTime data,
    required String horaInicio,
    required String horaFim,
  }) async {
    try {
      final response = await _httpClient.post(
        '/vagas',
        body: _vagaBody(
          descricao: descricao,
          valor: valor,
          data: data,
          horaInicio: horaInicio,
          horaFim: horaFim,
        ),
      );
      return VagaModel.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    } on TokenException {
      rethrow;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('=== CREATE VAGA ERROR ===');
        debugPrint('Error: $e');
      }
      rethrow;
    }
  }

  /// PUT /vagas/:id — atualiza uma vaga própria (só permitido pelo backend
  /// enquanto o status for ABERTA).
  Future<VagaEntity> updateVaga({
    required int id,
    required String descricao,
    required double valor,
    required DateTime data,
    required String horaInicio,
    required String horaFim,
  }) async {
    try {
      final response = await _httpClient.put(
        '/vagas/$id',
        body: _vagaBody(
          descricao: descricao,
          valor: valor,
          data: data,
          horaInicio: horaInicio,
          horaFim: horaFim,
        ),
      );
      return VagaModel.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    } on TokenException {
      rethrow;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('=== UPDATE VAGA ERROR ===');
        debugPrint('Error: $e');
      }
      rethrow;
    }
  }

  /// DELETE /vagas/:id — exclui uma vaga própria (só permitido pelo backend
  /// enquanto o status for ABERTA).
  Future<void> deleteVaga(int id) async {
    try {
      await _httpClient.delete('/vagas/$id');
    } on TokenException {
      rethrow;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('=== DELETE VAGA ERROR ===');
        debugPrint('Error: $e');
      }
      rethrow;
    }
  }

  Map<String, dynamic> _vagaBody({
    required String descricao,
    required double valor,
    required DateTime data,
    required String horaInicio,
    required String horaFim,
  }) {
    return {
      'descricao': descricao,
      'valor': valor,
      'data': data.toIso8601String().split('T').first,
      'horaInicio': horaInicio,
      'horaFim': horaFim,
    };
  }
}
