import 'vagas_entity.dart';

/// Status possíveis de um agendamento (enum AgendamentoStatus do backend).
///
/// PENDENTE/CONFIRMADO/CANCELADO existem hoje; CONCLUIDO faz parte do
/// contrato pedido pra API (ver docs/PROMPT_API.md).
class AgendamentoStatus {
  AgendamentoStatus._();
  static const pendente = 'PENDENTE';
  static const confirmado = 'CONFIRMADO';
  static const cancelado = 'CANCELADO';
  static const concluido = 'CONCLUIDO';
}

/// Dados resumidos do entregador num agendamento — só vêm preenchidos na
/// visão do restaurante (GET /agendamentos/restaurante). Na visão do
/// próprio entregador o backend não manda, já que é implícito no token.
class MotoboyResumoEntity {
  final int? id;
  final String nome;
  final String? telefone;
  final String? tipoVeiculo;
  final String? marcaModelo;
  final String? placa;

  const MotoboyResumoEntity({
    this.id,
    required this.nome,
    this.telefone,
    this.tipoVeiculo,
    this.marcaModelo,
    this.placa,
  });

  String get veiculoDescricao {
    final partes = [
      tipoVeiculo,
      marcaModelo,
      placa,
    ].where((p) => p != null && p.trim().isNotEmpty).cast<String>().toList();
    return partes.isEmpty ? 'Veículo não informado' : partes.join(' · ');
  }
}

/// Representa um agendamento (entregador × vaga).
class AgendamentoEntity {
  final int? id;
  final VagaEntity? vaga;
  final String status;
  final MotoboyResumoEntity? motoboy;

  const AgendamentoEntity({
    this.id,
    this.vaga,
    required this.status,
    this.motoboy,
  });

  String get statusNormalizado => status.trim().toUpperCase();

  bool get isAtivo =>
      statusNormalizado == AgendamentoStatus.confirmado ||
      statusNormalizado == AgendamentoStatus.pendente;

  /// Ainda vai acontecer (ou está acontecendo agora) e não foi cancelado.
  bool get isProximo => isAtivo && !(vaga?.jaTerminou ?? false);

  /// Entregador/restaurante ainda podem cancelar (antes do turno começar).
  bool get podeCancelar => isAtivo && !(vaga?.jaComecou ?? false);

  /// Restaurante pode marcar como concluído depois que o turno começou.
  bool get podeConcluir =>
      statusNormalizado == AgendamentoStatus.confirmado &&
      (vaga?.jaComecou ?? false);
}
