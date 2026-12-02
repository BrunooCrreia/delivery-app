part of '../home_screen.dart';

// ─── Agrupamento de pins (clustering) ────────────────────────────────────────

/// Restaurantes que ficariam sobrepostos na tela viram uma bolha só
/// ("3 · até R$ 150"). Ao aproximar o zoom, a bolha se desfaz nos pins.
class _Agrupamento {
  _Agrupamento(this.pontos);

  final List<_PontoRestaurante> pontos;

  bool get unico => pontos.length == 1;

  LatLng get centro {
    var lat = 0.0, lng = 0.0;
    for (final p in pontos) {
      lat += p.posicao.latitude;
      lng += p.posicao.longitude;
    }
    return LatLng(lat / pontos.length, lng / pontos.length);
  }

  bool get temLivre => pontos.any((p) => p.temLivre);

  double get maiorValor {
    final base = temLivre ? pontos.where((p) => p.temLivre) : pontos;
    return base.map((p) => p.maiorValor).reduce((a, b) => a > b ? a : b);
  }

  /// Agrupa por distância em pixels. Usa o nível de zoom inteiro, então os
  /// grupos não ficam "piscando" durante a pinça — só mudam ao cruzar um nível.
  static List<_Agrupamento> calcular(
    List<_PontoRestaurante> pontos,
    MapCamera camera, {
    double raioPx = 64,
  }) {
    final zoom = camera.zoom.floorToDouble();
    // Livres e de maior valor primeiro: puxam os vizinhos pro grupo deles.
    final ordenados = [...pontos]
      ..sort((a, b) {
        final livre = (b.temLivre ? 1 : 0).compareTo(a.temLivre ? 1 : 0);
        return livre != 0 ? livre : b.maiorValor.compareTo(a.maiorValor);
      });
    final px = [
      for (final p in ordenados) camera.projectAtZoom(p.posicao, zoom),
    ];
    final usado = List<bool>.filled(ordenados.length, false);
    final grupos = <_Agrupamento>[];

    for (var i = 0; i < ordenados.length; i++) {
      if (usado[i]) continue;
      usado[i] = true;
      final membros = [ordenados[i]];
      for (var j = i + 1; j < ordenados.length; j++) {
        if (!usado[j] && (px[j] - px[i]).distance <= raioPx) {
          usado[j] = true;
          membros.add(ordenados[j]);
        }
      }
      grupos.add(_Agrupamento(membros));
    }
    return grupos;
  }
}

/// Camada de pins com agrupamento. Fica dentro do FlutterMap e se redesenha
/// com a câmera; o cálculo só é refeito quando muda o nível de zoom ou a
/// lista de restaurantes.
class _ClusterLayer extends StatefulWidget {
  const _ClusterLayer({
    required this.pontos,
    required this.onTapPonto,
    required this.onTapGrupo,
  });

  final List<_PontoRestaurante> pontos;
  final ValueChanged<_PontoRestaurante> onTapPonto;
  final ValueChanged<_Agrupamento> onTapGrupo;

  @override
  State<_ClusterLayer> createState() => _ClusterLayerState();
}

class _ClusterLayerState extends State<_ClusterLayer> {
  List<_PontoRestaurante>? _pontosCache;
  double? _zoomCache;
  List<_Agrupamento> _grupos = const [];

  @override
  Widget build(BuildContext context) {
    final camera = MapCamera.of(context);
    final zoom = camera.zoom.floorToDouble();
    if (!identical(_pontosCache, widget.pontos) || _zoomCache != zoom) {
      _pontosCache = widget.pontos;
      _zoomCache = zoom;
      _grupos = _Agrupamento.calcular(widget.pontos, camera)
        // Ocupados por baixo, livres e bolhas por cima.
        ..sort((a, b) {
          int peso(_Agrupamento g) => (g.temLivre ? 2 : 0) + (g.unico ? 0 : 1);
          return peso(a).compareTo(peso(b));
        });
    }

    return MarkerLayer(
      markers: [
        for (final g in _grupos)
          g.unico
              ? Marker(
                  point: g.pontos.first.posicao,
                  width: 84,
                  height: 76,
                  alignment: Alignment.topCenter,
                  // RepaintBoundary: arrastar o mapa só move a imagem já
                  // desenhada do pin, sem redesenhar sombra/texto.
                  child: RepaintBoundary(
                    child: _RestaurantePin(
                      ponto: g.pontos.first,
                      onTap: () => widget.onTapPonto(g.pontos.first),
                    ),
                  ),
                )
              : Marker(
                  point: g.centro,
                  width: 84,
                  height: 84,
                  alignment: Alignment.topCenter,
                  child: RepaintBoundary(
                    child: _GrupoPin(
                      grupo: g,
                      onTap: () => widget.onTapGrupo(g),
                    ),
                  ),
                ),
      ],
    );
  }
}

/// Bolha de um grupo: quantos restaurantes + maior valor. Toque aproxima.
class _GrupoPin extends StatelessWidget {
  const _GrupoPin({required this.grupo, required this.onTap});

  final _Agrupamento grupo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final livre = grupo.temLivre;
    final cor = livre ? _orange : const Color(0xFF9AA3B8);
    final qtd = grupo.pontos.length;

    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
              boxShadow: const [
                BoxShadow(
                  color: Colors.black26,
                  blurRadius: 4,
                  offset: Offset(0, 1),
                ),
              ],
            ),
            child: Text(
              'até ${Fmt.moedaCurta(grupo.maiorValor)}',
              style: TextStyle(
                color: livre ? _navy : _textSecondary,
                fontSize: 10.5,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.2,
              ),
            ),
          ),
          const SizedBox(height: 3),
          // Halo + círculo com o número de restaurantes.
          Container(
            width: 54,
            height: 54,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: cor.withValues(alpha: 0.22),
              shape: BoxShape.circle,
            ),
            child: Container(
              width: 42,
              height: 42,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: cor,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2.5),
                boxShadow: [
                  BoxShadow(
                    color: cor.withValues(alpha: 0.45),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Text(
                '$qtd',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Lista dos restaurantes de um grupo — usada quando não dá pra aproximar
/// mais (restaurantes praticamente no mesmo endereço).
class _GrupoSheet extends StatelessWidget {
  const _GrupoSheet({
    required this.grupo,
    required this.distancia,
    required this.onTapPonto,
  });

  final _Agrupamento grupo;
  final double? Function(_PontoRestaurante) distancia;
  final ValueChanged<_PontoRestaurante> onTapPonto;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E2540) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.fromLTRB(
        12,
        12,
        12,
        12 + MediaQuery.of(context).padding.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const _SheetHandle(),
          const SizedBox(height: 8),
          for (final p in grupo.pontos)
            ListTile(
              leading: _RestaurantAvatar(name: p.nome),
              title: Text(
                p.nome,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text(
                [
                  p.livres.length == 1
                      ? '1 turno livre'
                      : '${p.livres.length} turnos livres',
                  if (distancia(p) != null) Fmt.distancia(distancia(p)!),
                ].join(' · '),
              ),
              trailing: Text(
                Fmt.moedaCurta(p.maiorValor),
                style: const TextStyle(
                  color: _orange,
                  fontWeight: FontWeight.w800,
                ),
              ),
              onTap: () => onTapPonto(p),
            ),
        ],
      ),
    );
  }
}
