/// Helpers de formatação usados nas telas de vagas/agendamentos.
///
/// Centralizados aqui pra não repetir `toStringAsFixed(2).replaceAll(...)` e
/// `substring(0, 5)` espalhados (o `substring` quebrava com string vazia).
class Fmt {
  Fmt._();

  /// R$ 1.234,50
  static String moeda(double valor) {
    final negativo = valor < 0;
    final partes = valor.abs().toStringAsFixed(2).split('.');
    final inteiro = partes[0].replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => '.',
    );
    return '${negativo ? '-' : ''}R\$ $inteiro,${partes[1]}';
  }

  /// R$ 45 (sem centavos) — usado nos pins do mapa.
  static String moedaCurta(double valor) => 'R\$ ${valor.toStringAsFixed(0)}';

  /// 05/11/2026
  static String data(DateTime d) => '${_pad(d.day)}/${_pad(d.month)}/${d.year}';

  /// 05/11
  static String dataCurta(DateTime d) => '${_pad(d.day)}/${_pad(d.month)}';

  /// "Hoje", "Amanhã", "Qua, 05/11"
  static String dataRelativa(DateTime d) {
    final hoje = _dateOnly(DateTime.now());
    final alvo = _dateOnly(d);
    final diff = alvo.difference(hoje).inDays;
    if (diff == 0) return 'Hoje';
    if (diff == 1) return 'Amanhã';
    if (diff == -1) return 'Ontem';
    return '${_diasSemana[alvo.weekday - 1]}, ${dataCurta(alvo)}';
  }

  /// "11:00:00" → "11:00"
  static String hora(String hhmmss) {
    final t = hhmmss.trim();
    if (t.length >= 5) return t.substring(0, 5);
    return t.isEmpty ? '--:--' : t;
  }

  /// "11:00 – 15:00"
  static String intervalo(String inicio, String fim) =>
      '${hora(inicio)} – ${hora(fim)}';

  /// 850 m / 2,4 km
  static String distancia(double metros) {
    if (metros < 1000) return '${metros.round()} m';
    return '${(metros / 1000).toStringAsFixed(1).replaceAll('.', ',')} km';
  }

  /// (11) 98765-4321 a partir de dígitos.
  static String telefone(String? raw) {
    if (raw == null) return '';
    final d = raw.replaceAll(RegExp(r'\D'), '');
    if (d.length == 11) {
      return '(${d.substring(0, 2)}) ${d.substring(2, 7)}-${d.substring(7)}';
    }
    if (d.length == 10) {
      return '(${d.substring(0, 2)}) ${d.substring(2, 6)}-${d.substring(6)}';
    }
    return raw;
  }

  static DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  static String _pad(int n) => n.toString().padLeft(2, '0');

  static const _diasSemana = ['Seg', 'Ter', 'Qua', 'Qui', 'Sex', 'Sáb', 'Dom'];
}
