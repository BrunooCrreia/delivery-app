import 'restaurante_entity.dart';

/// Status possíveis de uma vaga (enum VagaStatus do backend).
///
/// ABERTA/CONFIRMADA existem hoje; CONCLUIDA/CANCELADA fazem parte do
/// contrato pedido pra API (ver docs/PROMPT_API.md) e já são tratadas aqui
/// pra que o app funcione assim que o backend passar a enviá-las.
class VagaStatus {
  VagaStatus._();
  static const aberta = 'ABERTA';
  static const confirmada = 'CONFIRMADA';
  static const concluida = 'CONCLUIDA';
  static const cancelada = 'CANCELADA';
}

class VagaEntity {
  final int? id;
  final String descricao;
  final double valor;
  final DateTime data;
  final String horaInicio;
  final String horaFim;
  final String status;
  final double? latitude;
  final double? longitude;
  final RestauranteEntity? restaurante;

  /// O entregador logado já tem um turno ativo que bate com este horário.
  /// A vaga continua aparecendo, mas fica indisponível pra ele (só ela —
  /// vagas em outros horários seguem livres). Vem do backend (GET /vagas com
  /// token de MOTOBOY) e o app também calcula localmente com a agenda.
  final bool conflitoHorario;

  const VagaEntity({
    this.id,
    required this.descricao,
    required this.valor,
    required this.data,
    required this.horaInicio,
    required this.horaFim,
    required this.status,
    this.latitude,
    this.longitude,
    this.restaurante,
    this.conflitoHorario = false,
  });

  /// Cópia desta vaga com [conflitoHorario] trocado.
  VagaEntity comConflito(bool conflito) => VagaEntity(
    id: id,
    descricao: descricao,
    valor: valor,
    data: data,
    horaInicio: horaInicio,
    horaFim: horaFim,
    status: status,
    latitude: latitude,
    longitude: longitude,
    restaurante: restaurante,
    conflitoHorario: conflito,
  );

  /// Os dois turnos se sobrepõem (um começa antes do outro terminar).
  /// Encostar — um acaba 15:00 e o outro começa 15:00 — não conta.
  bool sobrepoe(VagaEntity outra) =>
      inicio.isBefore(outra.fim) && outra.inicio.isBefore(fim);

  String get statusNormalizado => status.trim().toUpperCase();

  bool get isAberta => statusNormalizado == VagaStatus.aberta;

  /// Data + hora de início do turno.
  DateTime get inicio => _combinar(horaInicio);

  /// Data + hora de fim do turno. Se o fim for antes do início (turno que
  /// vira a noite, ex. 18:00 – 02:00), considera o dia seguinte.
  DateTime get fim {
    final f = _combinar(horaFim);
    return f.isAfter(inicio) ? f : f.add(const Duration(days: 1));
  }

  /// O turno já começou (não dá mais pra se candidatar).
  bool get jaComecou => DateTime.now().isAfter(inicio);

  /// O turno já terminou.
  bool get jaTerminou => DateTime.now().isAfter(fim);

  /// Coordenadas válidas pra exibir no mapa. O cadastro antigo enviava
  /// 0.0/0.0 fixo, o que joga o pin no meio do oceano — tratamos como
  /// "sem localização".
  bool get temLocalizacao =>
      latitude != null &&
      longitude != null &&
      !(latitude == 0 && longitude == 0);

  /// Disponível pra um entregador se candidatar agora.
  bool get disponivelParaCandidatura => isAberta && !jaComecou;

  /// Dá pra pedir esta vaga agora: aberta, não começou e não bate com
  /// outro turno do entregador.
  bool get podeAgendar => disponivelParaCandidatura && !conflitoHorario;

  /// Duração do turno em horas (ex. 4.5).
  double get duracaoHoras => fim.difference(inicio).inMinutes / 60;

  DateTime _combinar(String hhmmss) {
    final partes = hhmmss.split(':');
    final h = int.tryParse(partes.isNotEmpty ? partes[0] : '') ?? 0;
    final m = int.tryParse(partes.length > 1 ? partes[1] : '') ?? 0;
    return DateTime(data.year, data.month, data.day, h, m);
  }
}
