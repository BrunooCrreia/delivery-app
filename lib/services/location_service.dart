import 'package:geolocator/geolocator.dart';

/// Resultado de uma tentativa de obter a posição do aparelho.
class LocalizacaoResultado {
  final Position? posicao;
  final String? erro;

  const LocalizacaoResultado._(this.posicao, this.erro);

  const LocalizacaoResultado.ok(Position p) : this._(p, null);
  const LocalizacaoResultado.falha(String e) : this._(null, e);

  bool get sucesso => posicao != null;
}

/// Encapsula permissões + leitura do GPS pra reaproveitar no mapa, na lista
/// de vagas (distância) e no cadastro (coordenadas do restaurante).
class LocationService {
  const LocationService();

  /// Pede permissão se necessário e devolve a posição atual.
  /// Usa a última posição conhecida como atalho quando ela for recente.
  Future<LocalizacaoResultado> obterPosicaoAtual({bool precisao = true}) async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        return const LocalizacaoResultado.falha(
          'Ative o GPS/localização do aparelho.',
        );
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied) {
        return const LocalizacaoResultado.falha(
          'Permissão de localização negada.',
        );
      }
      if (permission == LocationPermission.deniedForever) {
        return const LocalizacaoResultado.falha(
          'Permissão de localização bloqueada. Libere nas configurações do aparelho.',
        );
      }

      if (!precisao) {
        final last = await Geolocator.getLastKnownPosition();
        if (last != null) return LocalizacaoResultado.ok(last);
      }

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: LocationSettings(
          accuracy: precisao ? LocationAccuracy.high : LocationAccuracy.medium,
          timeLimit: const Duration(seconds: 15),
        ),
      );
      return LocalizacaoResultado.ok(pos);
    } catch (_) {
      return const LocalizacaoResultado.falha(
        'Não foi possível obter sua localização.',
      );
    }
  }

  /// Distância em metros entre dois pontos.
  static double distanciaMetros(
    double lat1,
    double lng1,
    double lat2,
    double lng2,
  ) => Geolocator.distanceBetween(lat1, lng1, lat2, lng2);
}
