import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:http/http.dart' as http;
import 'package:http/retry.dart';
import 'package:latlong2/latlong.dart';

/// Cliente HTTP único para todos os tiles do app: reaproveita as conexões
/// (keep-alive) em vez de abrir uma nova a cada tile. Como é criado fora do
/// [NetworkTileProvider], o provider não fecha o cliente ao ser descartado.
final http.Client _clienteTiles = RetryClient(http.Client());

/// Provider de tiles do mapa.
///
/// - Cache em disco embutido do flutter_map (o tile volta do disco, sem rede).
/// - Aborta downloads de tiles que deixaram de ser necessários. Ao afastar o
///   zoom rápido, os tiles dos níveis intermediários (14, 13...) são
///   cancelados e a rede fica livre pro nível onde o usuário parou. Antes,
///   esses downloads iam até o fim e a tela ficava cinza esperando a fila.
/// - Tile que falhar vira transparente (mostra o fundo) em vez de erro no log.
///
/// Crie uma vez (no State) e reuse: um provider novo a cada build abre um
/// cliente HTTP novo.
NetworkTileProvider criarTileProviderMapa() =>
    NetworkTileProvider(httpClient: _clienteTiles, silenceExceptions: true);

/// Baixa e decodifica antes os tiles dos zooms mais afastados em volta de
/// [centro]. Afastar o zoom passa a usar a memória/disco na hora.
///
/// São poucas dezenas de tiles (uma tela em cada nível), feito uma vez.
Future<void> preCarregarTiles({
  required BuildContext context,
  required NetworkTileProvider provider,
  required List<String> urls,
  required LatLng centro,
  required Size tela,
  required List<int> zooms,
}) async {
  const crs = Epsg3857();
  const tamanho = 256.0;
  final semCancelar = Completer<void>().future;

  for (final url in urls) {
    final camada = TileLayer(
      urlTemplate: url,
      tileProvider: provider,
      userAgentPackageName: 'com.transdelivery.app',
    );
    for (final z in zooms) {
      final p = crs.latLngToOffset(centro, z.toDouble());
      final meiaL = tela.width / 2, meiaA = tela.height / 2;
      final maxTile = math.pow(2, z).toInt() - 1;
      final x0 = ((p.dx - meiaL) / tamanho).floor().clamp(0, maxTile);
      final x1 = ((p.dx + meiaL) / tamanho).floor().clamp(0, maxTile);
      final y0 = ((p.dy - meiaA) / tamanho).floor().clamp(0, maxTile);
      final y1 = ((p.dy + meiaA) / tamanho).floor().clamp(0, maxTile);

      for (var x = x0; x <= x1; x++) {
        for (var y = y0; y <= y1; y++) {
          if (!context.mounted) return;
          final img = provider.getImageWithCancelLoadingSupport(
            TileCoordinates(x, y, z),
            camada,
            semCancelar,
          );
          // Falha de rede aqui não importa: o TileLayer tenta de novo.
          await precacheImage(img, context, onError: (_, _) {});
        }
      }
    }
  }
}
