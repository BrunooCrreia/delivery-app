import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:transdelivery/core/entities/agendamento_entity.dart';
import 'package:transdelivery/core/models/agendamento_model.dart';
import 'package:transdelivery/utils/http_client.dart';

/// A vaga já foi pega por outro entregador (ou o entregador já tem um
/// turno no mesmo horário) — backend responde 409.
class AgendamentoConflitadoException implements Exception {
  final String message;
  const AgendamentoConflitadoException(this.message);

  @override
  String toString() => 'AgendamentoConflitadoException: $message';
}

/// Lançada quando a API responde 404 — o que acontece tanto se o id não
/// existe quanto se pertence a outro usuário. O backend não distingue os
/// dois casos (de propósito, pra não vazar quais ids existem), então a UI
/// também não deve tentar diferenciar.
class AgendamentoNaoEncontradoException implements Exception {
  final String message;
  const AgendamentoNaoEncontradoException(this.message);

  @override
  String toString() => 'AgendamentoNaoEncontradoException: $message';
}

class AgendamentoService {
  AgendamentoService({HttpClient? httpClient})
    : _httpClient = httpClient ?? HttpClient();

  final HttpClient _httpClient;

  // ── Entregador ────────────────────────────────────────────────────────────

  /// GET /agendamentos — agendamentos do entregador autenticado, cada um com
  /// a vaga embutida. Sempre responde um array puro.
  Future<List<AgendamentoEntity>> getAgendamentos() =>
      _getLista('/agendamentos');

  /// GET /agendamentos/:id
  Future<AgendamentoEntity> getAgendamentoById(int id) async {
    try {
      final response = await _httpClient.get('/agendamentos/$id');
      return AgendamentoModel.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    } on HttpException catch (e) {
      if (e.statusCode == 404) {
        throw const AgendamentoNaoEncontradoException(
          'Agendamento não encontrado.',
        );
      }
      rethrow;
    }
  }

  /// POST /agendamentos — entregador se candidata a uma vaga. O entregador
  /// é sempre derivado do JWT no backend; o body leva só o vagaId.
  Future<AgendamentoEntity> createAgendamento({required int vagaId}) async {
    try {
      final response = await _httpClient.post(
        '/agendamentos',
        body: {'vagaId': vagaId},
      );
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      return AgendamentoModel(
        id: data['id'] as int?,
        status: data['status'] as String? ?? '',
      );
    } on HttpException catch (e) {
      if (e.statusCode == 409) {
        throw AgendamentoConflitadoException(_traduzirConflito(e.message));
      }
      rethrow;
    }
  }

  // ── Restaurante ───────────────────────────────────────────────────────────

  /// GET /agendamentos/restaurante — agendamentos das vagas do restaurante
  /// autenticado, com a vaga e o entregador embutidos.
  Future<List<AgendamentoEntity>> getAgendamentosRestaurante() =>
      _getLista('/agendamentos/restaurante');

  // ── Ações (entregador ou restaurante dono da vaga) ────────────────────────

  /// PATCH /agendamentos/:id/cancelar — libera a vaga de volta (ABERTA).
  Future<AgendamentoEntity> cancelarAgendamento(int id) =>
      _acao(id, 'cancelar');

  /// PATCH /agendamentos/:id/concluir — restaurante confirma que o turno
  /// foi realizado.
  Future<AgendamentoEntity> concluirAgendamento(int id) =>
      _acao(id, 'concluir');

  // ── Internos ──────────────────────────────────────────────────────────────

  Future<List<AgendamentoEntity>> _getLista(String path) async {
    try {
      final response = await _httpClient.get(path);
      final jsonList = jsonDecode(response.body) as List<dynamic>;
      return jsonList
          .map((j) => AgendamentoModel.fromJson(j as Map<String, dynamic>))
          .toList();
    } on TokenException {
      rethrow;
    } on HttpException {
      rethrow;
    } catch (e) {
      if (kDebugMode) debugPrint('=== GET $path ERROR === $e');
      throw const HttpException('Resposta inválida do servidor.');
    }
  }

  Future<AgendamentoEntity> _acao(int id, String acao) async {
    try {
      final response = await _httpClient.patch('/agendamentos/$id/$acao');
      if (response.body.trim().isEmpty) {
        return AgendamentoModel(id: id, status: '');
      }
      return AgendamentoModel.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    } on HttpException catch (e) {
      if (e.statusCode == 404) {
        throw const AgendamentoNaoEncontradoException(
          'Agendamento não encontrado.',
        );
      }
      if (e.statusCode == 409) {
        throw AgendamentoConflitadoException(e.message);
      }
      // Rota ainda não implementada no backend: Spring responde 500 com
      // "No static resource ..." ou 405.
      if (e.statusCode == 405 ||
          (e.body?['error']?.toString().contains('No static resource') ??
              false)) {
        throw const HttpException(
          'Essa ação ainda não está disponível no servidor.',
        );
      }
      rethrow;
    }
  }

  String _traduzirConflito(String msg) {
    final m = msg.toLowerCase();
    if (m.contains('already has a motoboy') || m.contains('já possui')) {
      return 'Esta vaga já foi preenchida por outro entregador.';
    }
    return msg.isNotEmpty ? msg : 'Não foi possível agendar esta vaga.';
  }
}
