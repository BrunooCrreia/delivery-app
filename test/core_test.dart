import 'package:flutter_test/flutter_test.dart';
import 'package:transdelivery/core/entities/agendamento_entity.dart';
import 'package:transdelivery/core/entities/vagas_entity.dart';
import 'package:transdelivery/core/models/agendamento_model.dart';
import 'package:transdelivery/core/models/vagas_model.dart';
import 'package:transdelivery/utils/format.dart';

VagaEntity _vaga({
  required DateTime inicio,
  String horaFim = '23:59:00',
  String status = VagaStatus.aberta,
  double? lat = -23.5,
  double? lng = -46.6,
}) {
  String hhmm(DateTime d) =>
      '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}:00';
  return VagaEntity(
    id: 1,
    descricao: 'Turno',
    valor: 80,
    data: DateTime(inicio.year, inicio.month, inicio.day),
    horaInicio: hhmm(inicio),
    horaFim: horaFim,
    status: status,
    latitude: lat,
    longitude: lng,
  );
}

void main() {
  group('VagaEntity', () {
    test('conflito de horário: sobrepor bloqueia, encostar ou outro dia não', () {
      VagaEntity turno(int dia, String ini, String fim) => VagaEntity(
            descricao: 'T',
            valor: 100,
            data: DateTime(2026, 12, dia),
            horaInicio: ini,
            horaFim: fim,
            status: VagaStatus.aberta,
          );
      final meu = turno(5, '18:00:00', '22:00:00');

      expect(turno(5, '20:00:00', '23:00:00').sobrepoe(meu), isTrue);
      expect(turno(5, '22:00:00', '23:30:00').sobrepoe(meu), isFalse);
      expect(turno(6, '18:00:00', '22:00:00').sobrepoe(meu), isFalse);
      // Turno da madrugada (22–02) bate com um que começa 01:00 do dia seguinte.
      expect(turno(6, '01:00:00', '05:00:00')
          .sobrepoe(turno(5, '22:00:00', '02:00:00')), isTrue);

      final bloqueada = turno(5, '20:00:00', '23:00:00').comConflito(true);
      expect(bloqueada.conflitoHorario, isTrue);
      expect(bloqueada.podeAgendar, isFalse);
    });

    test('conflitoHorario vem do JSON do backend', () {
      final v = VagaModel.fromJson({
        'id': 1,
        'valor': 100,
        'data': '2026-12-05',
        'horaInicio': '18:00:00',
        'horaFim': '22:00:00',
        'status': 'ABERTA',
        'conflitoHorario': true,
      });
      expect(v.conflitoHorario, isTrue);
      expect(VagaModel.fromJson({
        'valor': 1, 'data': '2026-12-05', 'status': 'ABERTA',
      }).conflitoHorario, isFalse);
    });

    test('turno que vira a noite termina no dia seguinte', () {
      final v = VagaEntity(
        descricao: 'Noite',
        valor: 100,
        data: DateTime(2026, 12, 5),
        horaInicio: '18:00:00',
        horaFim: '02:00:00',
        status: VagaStatus.aberta,
      );
      expect(v.inicio, DateTime(2026, 12, 5, 18));
      expect(v.fim, DateTime(2026, 12, 6, 2));
      expect(v.duracaoHoras, 8);
    });

    test('vaga futura e aberta aceita candidatura', () {
      final v = _vaga(inicio: DateTime.now().add(const Duration(hours: 2)));
      expect(v.disponivelParaCandidatura, isTrue);
    });

    test('vaga que já começou não aceita candidatura', () {
      final v = _vaga(inicio: DateTime.now().subtract(const Duration(minutes: 5)));
      expect(v.jaComecou, isTrue);
      expect(v.disponivelParaCandidatura, isFalse);
    });

    test('vaga confirmada não aceita candidatura', () {
      final v = _vaga(
        inicio: DateTime.now().add(const Duration(days: 1)),
        status: VagaStatus.confirmada,
      );
      expect(v.disponivelParaCandidatura, isFalse);
    });

    test('coordenadas 0,0 contam como sem localização', () {
      final semLoc = _vaga(inicio: DateTime.now(), lat: 0, lng: 0);
      final nula = _vaga(inicio: DateTime.now(), lat: null, lng: null);
      final ok = _vaga(inicio: DateTime.now());
      expect(semLoc.temLocalizacao, isFalse);
      expect(nula.temLocalizacao, isFalse);
      expect(ok.temLocalizacao, isTrue);
    });
  });

  group('AgendamentoEntity', () {
    test('confirmado futuro: próximo e cancelável, não concluível', () {
      final a = AgendamentoEntity(
        id: 1,
        status: AgendamentoStatus.confirmado,
        vaga: _vaga(inicio: DateTime.now().add(const Duration(days: 1))),
      );
      expect(a.isProximo, isTrue);
      expect(a.podeCancelar, isTrue);
      expect(a.podeConcluir, isFalse);
    });

    test('confirmado já iniciado: concluível, não cancelável', () {
      final a = AgendamentoEntity(
        id: 1,
        status: AgendamentoStatus.confirmado,
        vaga: _vaga(inicio: DateTime.now().subtract(const Duration(hours: 1))),
      );
      expect(a.podeCancelar, isFalse);
      expect(a.podeConcluir, isTrue);
    });

    test('cancelado não é próximo nem cancelável', () {
      final a = AgendamentoEntity(
        id: 1,
        status: 'cancelado',
        vaga: _vaga(inicio: DateTime.now().add(const Duration(days: 1))),
      );
      expect(a.isProximo, isFalse);
      expect(a.podeCancelar, isFalse);
    });
  });

  group('Models (JSON da API)', () {
    test('VagaModel lê formato flat com endereço do restaurante', () {
      final v = VagaModel.fromJson({
        'id': 3,
        'descricao': 'Almoço',
        'valor': 80.5,
        'data': '2026-12-05',
        'horaInicio': '11:00:00',
        'horaFim': '15:00:00',
        'status': 'ABERTA',
        'latitude': -23.5,
        'longitude': -46.6,
        'restauranteId': 9,
        'restauranteNome': 'Cantina',
        'restauranteEndereco': 'Rua A',
        'restauranteNumero': '10',
        'restauranteBairro': 'Centro',
        'restauranteCidade': 'São Paulo',
      });
      expect(v.restaurante?.nome, 'Cantina');
      expect(v.restaurante?.enderecoResumido, 'Rua A, 10 · Centro · São Paulo');
    });

    test('VagaModel sem endereço (API atual) não quebra', () {
      final v = VagaModel.fromJson({
        'id': 3,
        'descricao': 'Almoço',
        'valor': 80,
        'data': '2026-12-05',
        'horaInicio': '11:00:00',
        'horaFim': '15:00:00',
        'status': 'ABERTA',
        'restauranteId': 9,
        'restauranteNome': 'Cantina',
      });
      expect(v.restaurante?.enderecoResumido, '');
    });

    test('AgendamentoModel lê motoboy da visão do restaurante', () {
      final a = AgendamentoModel.fromJson({
        'id': 12,
        'status': 'CONFIRMADO',
        'vaga': {
          'id': 3,
          'descricao': 'Almoço',
          'valor': 80,
          'data': '2026-12-05',
          'horaInicio': '11:00:00',
          'horaFim': '15:00:00',
          'status': 'CONFIRMADA',
          'restauranteId': 9,
          'restauranteNome': 'Cantina',
        },
        'motoboy': {
          'id': 7,
          'nome': 'João',
          'telefone': '11987654321',
          'tipoVeiculo': 'Moto',
          'placa': 'ABC1D23',
        },
      });
      expect(a.motoboy?.nome, 'João');
      expect(a.motoboy?.veiculoDescricao, 'Moto · ABC1D23');
      expect(a.vaga?.id, 3);
    });
  });

  group('Fmt', () {
    test('moeda no padrão brasileiro', () {
      expect(Fmt.moeda(80), r'R$ 80,00');
      expect(Fmt.moeda(1234.5), r'R$ 1.234,50');
    });

    test('hora tolera string curta', () {
      expect(Fmt.hora('11:00:00'), '11:00');
      expect(Fmt.hora(''), '--:--');
      expect(Fmt.hora('9'), '9');
    });

    test('distância', () {
      expect(Fmt.distancia(850), '850 m');
      expect(Fmt.distancia(2400), '2,4 km');
    });

    test('telefone', () {
      expect(Fmt.telefone('11987654321'), '(11) 98765-4321');
    });

    test('data relativa', () {
      final hoje = DateTime.now();
      expect(Fmt.dataRelativa(hoje), 'Hoje');
      expect(Fmt.dataRelativa(hoje.add(const Duration(days: 1))), 'Amanhã');
    });
  });
}
