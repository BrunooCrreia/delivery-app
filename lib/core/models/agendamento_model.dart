import '../entities/agendamento_entity.dart';
import 'vagas_model.dart';

class MotoboyResumoModel extends MotoboyResumoEntity {
  const MotoboyResumoModel({
    super.id,
    required super.nome,
    super.telefone,
    super.tipoVeiculo,
    super.marcaModelo,
    super.placa,
  });

  factory MotoboyResumoModel.fromJson(Map<String, dynamic> json) {
    return MotoboyResumoModel(
      id: json['id'] as int?,
      nome: (json['nome'] as String?)?.trim().isNotEmpty == true
          ? json['nome'] as String
          : 'Entregador',
      telefone: json['telefone'] as String?,
      tipoVeiculo: json['tipoVeiculo'] as String?,
      marcaModelo: json['marcaModelo'] as String?,
      placa: json['placa'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'nome': nome,
    'telefone': telefone,
    'tipoVeiculo': tipoVeiculo,
    'marcaModelo': marcaModelo,
    'placa': placa,
  };
}

class AgendamentoModel extends AgendamentoEntity {
  const AgendamentoModel({
    super.id,
    super.vaga,
    required super.status,
    super.motoboy,
  });

  /// Converte o JSON de GET /agendamentos, GET /agendamentos/:id,
  /// GET /agendamentos/restaurante e das ações PATCH (cancelar/concluir).
  ///
  /// "vaga" usa o mesmo shape flat (restauranteId/restauranteNome) de
  /// GET /vagas, então reaproveitamos o VagaModel.fromJson. "motoboy" só vem
  /// na visão do restaurante.
  factory AgendamentoModel.fromJson(Map<String, dynamic> json) {
    return AgendamentoModel(
      id: json['id'] as int?,
      vaga: json['vaga'] is Map<String, dynamic>
          ? VagaModel.fromJson(json['vaga'] as Map<String, dynamic>)
          : null,
      status: json['status'] as String? ?? '',
      motoboy: json['motoboy'] is Map<String, dynamic>
          ? MotoboyResumoModel.fromJson(json['motoboy'] as Map<String, dynamic>)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'vaga': vaga != null ? (vaga as VagaModel).toJson() : null,
      'status': status,
      'motoboy': (motoboy as MotoboyResumoModel?)?.toJson(),
    };
  }
}
