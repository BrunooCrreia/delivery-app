import 'dart:async';
import 'dart:ui' as ui;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart'
    show Clipboard, ClipboardData, SystemUiOverlayStyle;
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import '../services/agendamento_service.dart';
import '../services/auth_storage.dart';
import '../services/location_service.dart';
import '../services/perfil_service.dart';
import '../services/vagas_service.dart';
import '../utils/format.dart';
import '../utils/http_client.dart';
import '../utils/map_tile_provider.dart';
import '../utils/navegacao.dart';
import '../core/app_events.dart';
import '../core/entities/agendamento_entity.dart';
import '../core/entities/vagas_entity.dart';
import 'package:transdelivery/core/resources/app_strings.dart';
import 'package:transdelivery/core/routes/app_routes.dart';
import 'package:transdelivery/core/theme/system_bars.dart';
import 'package:transdelivery/core/theme/theme_notifier.dart';

part 'home/agendamento_sheets.dart';
part 'home/mapa_entregador.dart';
part 'home/perfil_tab.dart';
part 'home/restaurante_tabs.dart';

// ─── Paleta de marca ─────────────────────────────────────────────────────────
const _navy = Color(0xFF0D1B3E);
const _orange = Color(0xFFFF6B35);
const _green = Color(0xFF22C55E);
const _surface = Color(0xFFF0F4FF);
const _textSecondary = Color(0xFF6B7A9E);

/// Azul do chip "Preenchida" — o _navy puro some no modo escuro.
const _navyChip = Color(0xFF4F7BD9);

// ─── HomeScreen ──────────────────────────────────────────────────────────────

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;

  /// null enquanto o tipo de conta ainda está sendo lido do storage — evita
  /// mostrar o mapa do entregador por um instante pra um restaurante.
  bool? _isRestaurante;

  @override
  void initState() {
    super.initState();
    _loadUserTipo();
  }

  Future<void> _loadUserTipo() async {
    final isRestaurante = await AuthStorage().isRestaurante();
    if (mounted) {
      setState(() => _isRestaurante = isRestaurante);
    }
  }

  void _irPara(int index) => setState(() => _currentIndex = index);

  @override
  Widget build(BuildContext context) {
    final isRestaurante = _isRestaurante;
    if (isRestaurante == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator(color: _orange)),
      );
    }

    // Entregador: Mapa · Vagas (candidatar) · Agenda (meus turnos) · Perfil
    // Restaurante: Início (painel) · Vagas (CRUD) · Escala (quem vem) · Perfil
    final tabs = isRestaurante
        ? <Widget>[
            _RestauranteInicioTab(
              onVerVagas: () => _irPara(1),
              onVerEscala: () => _irPara(2),
            ),
            const _MinhasVagasTab(),
            const _EscalaTab(),
            const _PerfilTab(isRestaurante: true),
          ]
        : <Widget>[
            _HomeTab(onVerLista: () => _irPara(1)),
            const _VagasTab(),
            const _AgendamentosTab(),
            const _PerfilTab(isRestaurante: false),
          ];
    // Barra de status padrão das abas: segue o tema (mapa, Perfil rolado).
    // Cabeçalhos azul-marinho têm o próprio AnnotatedRegion, que vale por cima.
    final barrasPadrao = SystemBars.paraFundo(
      escuro: Theme.of(context).brightness == Brightness.dark,
    );

    return Scaffold(
      extendBody: true,
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: barrasPadrao,
        // TickerMode: abas escondidas param as animações (o pulso do mapa
        // continuava rodando com o entregador na aba Vagas/Perfil).
        child: IndexedStack(
          index: _currentIndex,
          children: [
            for (var i = 0; i < tabs.length; i++)
              TickerMode(enabled: i == _currentIndex, child: tabs[i]),
          ],
        ),
      ),
      bottomNavigationBar: _FloatingNavBar(
        currentIndex: _currentIndex,
        items: isRestaurante
            ? _FloatingNavBar.itemsRestaurante
            : _FloatingNavBar.itemsEntregador,
        onTap: _irPara,
      ),
    );
  }
}

// ─── Navbar flutuante custom ─────────────────────────────────────────────────

class _FloatingNavBar extends StatelessWidget {
  final int currentIndex;
  final List<_NavItem> items;
  final ValueChanged<int> onTap;

  const _FloatingNavBar({
    required this.currentIndex,
    required this.items,
    required this.onTap,
  });

  static final itemsEntregador = [
    _NavItem(icon: Icons.map_outlined, activeIcon: Icons.map, label: 'Mapa'),
    _NavItem(icon: Icons.work_outline, activeIcon: Icons.work, label: 'Vagas'),
    _NavItem(
      icon: Icons.calendar_today_outlined,
      activeIcon: Icons.calendar_today,
      label: 'Agenda',
      badge: _turnosProximos,
    ),
    _NavItem(
      icon: Icons.person_outline,
      activeIcon: Icons.person,
      label: 'Perfil',
    ),
  ];

  static const itemsRestaurante = [
    _NavItem(
      icon: Icons.dashboard_outlined,
      activeIcon: Icons.dashboard,
      label: 'Início',
    ),
    _NavItem(icon: Icons.work_outline, activeIcon: Icons.work, label: 'Vagas'),
    _NavItem(
      icon: Icons.groups_outlined,
      activeIcon: Icons.groups,
      label: 'Escala',
    ),
    _NavItem(
      icon: Icons.storefront_outlined,
      activeIcon: Icons.storefront,
      label: 'Perfil',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).padding.bottom;
    return Container(
      margin: EdgeInsets.fromLTRB(20, 0, 20, 12 + bottomInset),
      height: 64,
      decoration: BoxDecoration(
        color: _navy,
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(
            color: _navy.withValues(alpha: 0.35),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: List.generate(items.length, (i) {
          final isActive = i == currentIndex;
          final item = items[i];
          return Expanded(
            child: GestureDetector(
              onTap: () => onTap(i),
              behavior: HitTestBehavior.opaque,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: isActive
                          ? _orange.withValues(alpha: 0.18)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: _NavBadge(
                      valor: item.badge,
                      child: Icon(
                        isActive ? item.activeIcon : item.icon,
                        color: isActive ? _orange : Colors.white54,
                        size: 22,
                      ),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    item.label,
                    style: TextStyle(
                      color: isActive ? _orange : Colors.white38,
                      fontSize: 10,
                      fontWeight: isActive ? FontWeight.w600 : FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _NavItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;

  /// Número no selo do ícone (0 = sem selo).
  final ValueListenable<int>? badge;
  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    this.badge,
  });
}

/// Turnos do entregador que ainda vão acontecer — selo da aba Agenda.
/// Atualizado sempre que a agenda é carregada (Mapa e Agenda carregam).
final ValueNotifier<int> _turnosProximos = ValueNotifier<int>(0);

/// Selo laranja com número sobre o ícone da navbar.
class _NavBadge extends StatelessWidget {
  const _NavBadge({required this.valor, required this.child});

  final ValueListenable<int>? valor;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final v = valor;
    if (v == null) return child;
    return ValueListenableBuilder<int>(
      valueListenable: v,
      builder: (_, n, icone) => Badge(
        isLabelVisible: n > 0,
        label: Text(n > 9 ? '9+' : '$n'),
        backgroundColor: _orange,
        textColor: Colors.white,
        offset: const Offset(6, -6),
        child: icone,
      ),
      child: child,
    );
  }
}

// ─── Dados do entregador (compartilhado entre Mapa e Vagas) ──────────────────

/// Vagas que o entregador pode pegar agora + o próximo turno dele.
///
/// GET /vagas devolve todas as vagas (inclusive já confirmadas e passadas),
/// então filtramos aqui: só ABERTA, que ainda não começou e que não seja uma
/// que o próprio entregador já agendou.
class _DadosEntregador {
  final List<VagaEntity> vagas;
  final List<AgendamentoEntity> agendamentos;
  const _DadosEntregador(this.vagas, this.agendamentos);

  AgendamentoEntity? get proximoTurno {
    final proximos =
        agendamentos.where((a) => a.isProximo && a.vaga != null).toList()
          ..sort((a, b) => a.vaga!.inicio.compareTo(b.vaga!.inicio));
    return proximos.isEmpty ? null : proximos.first;
  }
}

Future<_DadosEntregador> _carregarDadosEntregador(
  VagasService vagasService,
  AgendamentoService agendamentoService,
) async {
  // Começa junto com a agenda. O ignore() evita "Unhandled Exception" se a
  // busca falhar antes do await lá embaixo (o erro continua chegando nele).
  final vagasFuture = vagasService.getVagas()..ignore();
  List<AgendamentoEntity> agendamentos = const [];
  try {
    agendamentos = await agendamentoService.getAgendamentos();
  } on TokenException {
    rethrow;
  } catch (_) {
    // Sem a agenda ainda dá pra mostrar as vagas.
  }
  final vagas = await vagasFuture;
  final meusTurnos = agendamentos
      .where((a) => a.isAtivo)
      .map((a) => a.vaga)
      .whereType<VagaEntity>()
      .toList();
  final idsAgendados = meusTurnos.map((v) => v.id).whereType<int>().toSet();
  // Vagas que batem com um turno já agendado continuam na lista, mas ficam
  // indisponíveis (só no horário daquele turno). O backend já manda
  // conflitoHorario; o cálculo local cobre a agenda recém-alterada.
  final disponiveis =
      vagas
          .where(
            (v) => v.disponivelParaCandidatura && !idsAgendados.contains(v.id),
          )
          .map(
            (v) => v.conflitoHorario || meusTurnos.any(v.sobrepoe)
                ? v.comConflito(true)
                : v,
          )
          .toList()
        ..sort((a, b) => a.inicio.compareTo(b.inicio));
  _turnosProximos.value = agendamentos.where((a) => a.isProximo).length;
  return _DadosEntregador(disponiveis, agendamentos);
}

double? _distanciaAte(Position? posicao, VagaEntity vaga) {
  if (posicao == null || !vaga.temLocalizacao) return null;
  return LocationService.distanciaMetros(
    posicao.latitude,
    posicao.longitude,
    vaga.latitude!,
    vaga.longitude!,
  );
}

/// true enquanto uma saída por sessão expirada está em andamento.
bool _saindoPorSessao = false;

/// Trata TokenException de forma padrão: limpa a sessão e volta pro login.
///
/// Várias abas carregam ao mesmo tempo: com o token vencido, todas recebem
/// 401 juntas. Só a primeira age; antes, cada uma empilhava e removia uma
/// tela de login, e o app falava com telas que já estavam saindo (erro
/// "deactivated widget" e login que não abria a Home).
Future<void> _sessaoExpirada(BuildContext context, [String? mensagem]) async {
  if (_saindoPorSessao || !context.mounted) return;
  _saindoPorSessao = true;
  try {
    // Pega Navigator/Messenger enquanto a tela ainda está ativa.
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    await AuthStorage().logout();
    navigator.pushNamedAndRemoveUntil(AppRoutes.login, (_) => false);
    messenger.showSnackBar(
      SnackBar(
        content: Text(mensagem ?? 'Sessão expirada. Faça login novamente.'),
      ),
    );
  } finally {
    // As outras chamadas 401 que ainda estão chegando são ignoradas.
    Future.delayed(const Duration(seconds: 2), () => _saindoPorSessao = false);
  }
}

// ─── Home Tab (Mapa do entregador) ───────────────────────────────────────────

class _HomeTab extends StatefulWidget {
  const _HomeTab({required this.onVerLista});

  final VoidCallback onVerLista;

  @override
  State<_HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<_HomeTab>
    with SingleTickerProviderStateMixin {
  static const LatLng _defaultCenter = LatLng(-23.5505, -46.6333);

  Position? _position;
  bool _locationLoading = true;
  late final MapController _mapController;
  StreamSubscription<Position>? _positionSub;

  // Animação suave da câmera (toque no grupo / centralizar).
  // Criado no initState, não `late` preguiçoso: se nunca fosse usado, seria
  // criado pela 1ª vez dentro do dispose() — isso lança erro, interrompe a
  // limpeza da Home e deixa um Scaffold "fantasma" que quebrava o SnackBar
  // do login depois de sair da conta.
  late final AnimationController _cameraAnim;
  VoidCallback? _cameraTick;

  final VagasService _vagasService = VagasService();
  final AgendamentoService _agendamentoService = AgendamentoService();

  /// Restaurantes no mapa. Agrupado só quando as vagas chegam (não a cada
  /// build): com mil vagas, refazer isso a cada atualização do GPS pesava, e
  /// uma lista nova também invalidava o cache de agrupamento dos pins.
  List<_PontoRestaurante> _pontos = const [];
  bool _isRefreshing = false;

  /// Um provider só pra vida toda da aba (antes era criado a cada build).
  final NetworkTileProvider _tiles = criarTileProviderMapa();
  bool _tilesPreCarregados = false;

  @override
  void initState() {
    super.initState();
    _mapController = MapController();
    _cameraAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 450),
    );
    _initLocation();
    _loadVagas();
    AppEvents.dadosAlterados.addListener(_loadVagas);
  }

  /// Depois que o mapa abriu, baixa em segundo plano os zooms 12 e 13 em
  /// volta do entregador: afastar o zoom rápido já encontra os tiles prontos.
  void _preCarregarZoomAfastado(LatLng centro, bool isDark) {
    if (_tilesPreCarregados) return;
    _tilesPreCarregados = true;
    // Espera os tiles da tela inicial terminarem pra não disputar a rede.
    Future.delayed(const Duration(seconds: 3), () {
      if (!mounted) return;
      preCarregarTiles(
        context: context,
        provider: _tiles,
        urls: _MapaEstilo.camadas(isDark),
        centro: centro,
        tela: MediaQuery.sizeOf(context),
        zooms: const [13, 12],
      );
    });
  }

  @override
  void dispose() {
    AppEvents.dadosAlterados.removeListener(_loadVagas);
    _positionSub?.cancel();
    _cameraAnim.dispose();
    _mapController.dispose();
    super.dispose();
  }

  Future<void> _loadVagas() async {
    if (!mounted) return;
    setState(() => _isRefreshing = true);
    try {
      final dados = await _carregarDadosEntregador(
        _vagasService,
        _agendamentoService,
      );
      if (!mounted) return;
      setState(() => _pontos = _PontoRestaurante.agrupar(dados.vagas));
    } on TokenException catch (e) {
      if (mounted) await _sessaoExpirada(context, e.message);
    } catch (_) {
      // mapa continua funcional sem as vagas
    } finally {
      if (mounted) setState(() => _isRefreshing = false);
    }
  }

  Future<void> _initLocation() async {
    // Posição rápida (última conhecida ou leitura com limite de 15s). Assim o
    // mapa nunca fica preso na tela de carregamento esperando o GPS.
    final r = await const LocationService().obterPosicaoAtual(precisao: false);
    if (!mounted) return;
    setState(() {
      if (r.sucesso) _position = r.posicao;
      _locationLoading = false;
    });
    if (!r.sucesso) return; // sem permissão/GPS: mapa abre no centro padrão

    _positionSub =
        Geolocator.getPositionStream(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
            distanceFilter: 10,
          ),
        ).listen(
          (pos) {
            if (!mounted) return;
            setState(() => _position = pos);
          },
          onError: (_) {
            // mantém a última posição conhecida
          },
        );
  }

  /// Move a câmera com animação até [centro]/[zoom].
  void _animarCamera(LatLng centro, double zoom) {
    final cam = _mapController.camera;
    final curva = CurvedAnimation(
      parent: _cameraAnim,
      curve: Curves.easeInOutCubic,
    );
    final lat = Tween(begin: cam.center.latitude, end: centro.latitude);
    final lng = Tween(begin: cam.center.longitude, end: centro.longitude);
    final z = Tween(begin: cam.zoom, end: zoom);

    if (_cameraTick != null) _cameraAnim.removeListener(_cameraTick!);
    _cameraTick = () => _mapController.move(
      LatLng(lat.evaluate(curva), lng.evaluate(curva)),
      z.evaluate(curva),
    );
    _cameraAnim
      ..addListener(_cameraTick!)
      ..forward(from: 0);
  }

  /// Centro de câmera que deixa [alvo] no meio da parte do mapa que está
  /// visível (entre a barra do topo e a navbar flutuante).
  LatLng _centroCompensado(LatLng alvo, double zoom) {
    final cam = _mapController.camera;
    final topo = MediaQuery.paddingOf(context).top + 56;
    final deslocamento = (MediaQuery.paddingOf(context).bottom - topo) / 2;
    final p = cam.projectAtZoom(alvo, zoom);
    return cam.unprojectAtZoom(p.translate(0, deslocamento), zoom);
  }

  void _centerOnUser() {
    if (_position == null) return;
    const zoom = 15.0;
    _animarCamera(
      _centroCompensado(
        LatLng(_position!.latitude, _position!.longitude),
        zoom,
      ),
      zoom,
    );
  }

  /// Toque num grupo: aproxima até separar os restaurantes. Se já estão
  /// praticamente no mesmo endereço (não dá pra separar), lista eles.
  void _abrirGrupo(_Agrupamento g) {
    final cam = _mapController.camera;
    final topo = MediaQuery.paddingOf(context).top + 72;
    final alvo = CameraFit.coordinates(
      coordinates: [for (final p in g.pontos) p.posicao],
      padding: EdgeInsets.fromLTRB(
        60,
        topo,
        60,
        MediaQuery.paddingOf(context).bottom + 60,
      ),
      maxZoom: _MapaEstilo.zoomMaximo,
    ).fit(cam);

    if (alvo.zoom - cam.zoom >= 0.5) {
      _animarCamera(alvo.center, alvo.zoom);
      return;
    }
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _GrupoSheet(
        grupo: g,
        distancia: (p) => _distanciaAte(_position, p.vagas.first),
        onTapPonto: (p) {
          Navigator.pop(ctx);
          _abrirPonto(p);
        },
      ),
    );
  }

  /// Atalho das fichas do mapa pra aba Vagas (lista completa com filtros).
  void _irParaVagas(BuildContext sheetContext) {
    Navigator.pop(sheetContext);
    widget.onVerLista();
  }

  void _abrirVaga(VagaEntity v) => _showVagaSheet(
    context,
    v,
    distanciaMetros: _distanciaAte(_position, v),
    onVerTodas: _irParaVagas,
  );

  /// Um restaurante costuma ter várias vagas no mesmo ponto: com uma só,
  /// abre direto; com várias, lista os turnos dele.
  void _abrirPonto(_PontoRestaurante p) {
    if (p.vagas.length == 1) {
      _abrirVaga(p.vagas.first);
      return;
    }
    final dist = _distanciaAte(_position, p.vagas.first);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _PontoRestauranteSheet(
        ponto: p,
        distanciaMetros: dist,
        onTapVaga: (v) {
          Navigator.pop(ctx);
          _abrirVaga(v);
        },
        onVerTodas: () => _irParaVagas(ctx),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_locationLoading) {
      return const _LocationLoadingScreen();
    }

    final center = _position != null
        ? LatLng(_position!.latitude, _position!.longitude)
        : _defaultCenter;

    // Scaffold(extendBody: true) já soma a altura da navbar flutuante (e da
    // barra do sistema) no padding de baixo do corpo.
    final navBarHeight = MediaQuery.paddingOf(context).bottom;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    _preCarregarZoomAfastado(center, isDark);

    // Mapa limpo: só pins, a marca no topo e os dois botões. Os detalhes
    // aparecem ao tocar num pin (com atalho pra aba Vagas).
    return Stack(
      children: [
        // ── Mapa ──
        FlutterMap(
          mapController: _mapController,
          options: MapOptions(
            initialCenter: center,
            initialZoom: 15,
            // Afastar demais obriga a baixar dezenas de tiles de uma vez e a
            // tela fica cinza até carregar. 12 ainda mostra a cidade inteira.
            minZoom: _MapaEstilo.zoomMinimo,
            maxZoom: _MapaEstilo.zoomMaximo,
            // Mesma cor do mapa: o que ainda não carregou quase não aparece.
            backgroundColor: _MapaEstilo.fundo(isDark),
            // Girar força recarregar tiles e não ajuda o entregador.
            interactionOptions: const InteractionOptions(
              flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
            ),
          ),
          children: [
            // Estilo minimalista: ruas em cinza, sem cor de parque/avenida,
            // só os nomes das ruas. Sem chave usa o Esri Gray Canvas (base +
            // camada de nomes); com --dart-define=MAPTILER_KEY=... usa o
            // MapTiler Dataviz.
            for (final url in _MapaEstilo.camadas(isDark))
              TileLayer(
                urlTemplate: url,
                userAgentPackageName: 'com.transdelivery.app',
                tileProvider: _tiles,
                maxNativeZoom: 16,
                // Guarda mais tiles em volta da tela: voltar/arrastar não
                // recarrega o que já foi visto.
                keepBuffer: 4,
                panBuffer: 1,
              ),
            // Restaurantes que se sobrepõem na tela viram uma bolha só.
            _ClusterLayer(
              pontos: _pontos,
              onTapPonto: _abrirPonto,
              onTapGrupo: _abrirGrupo,
            ),
            if (_position != null)
              MarkerLayer(
                markers: [
                  Marker(
                    point: center,
                    width: 72,
                    height: 72,
                    child: _LocationMarker(posicao: center),
                  ),
                ],
              ),
          ],
        ),

        // ── Status bar superior ──
        const Positioned(top: 0, left: 0, right: 0, child: _TopStatusBar()),

        // ── Créditos do mapa (exigidos pelo provedor) ──
        Positioned(
          left: 12,
          top: MediaQuery.of(context).padding.top + 52,
          child: Text(
            _MapaEstilo.creditos,
            style: TextStyle(
              fontSize: 9,
              color: (isDark ? Colors.white : Colors.black).withValues(
                alpha: 0.45,
              ),
            ),
          ),
        ),

        // ── FABs de ação ──
        Positioned(
          right: 16,
          bottom: navBarHeight + 16,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _MapFab(
                heroTag: 'refresh',
                onPressed: _isRefreshing ? null : _loadVagas,
                child: _isRefreshing
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.refresh),
              ),
              const SizedBox(height: 10),
              _MapFab(
                heroTag: 'recenter',
                onPressed: _centerOnUser,
                child: const Icon(Icons.my_location),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ─── Detalhes da vaga (bottom sheet do entregador) ───────────────────────────

/// [onVerTodas]: quando aberto pelo mapa, mostra o atalho "Ver todas as
/// vagas" (recebe o context da ficha, pra fechá-la antes de trocar de aba).
void _showVagaSheet(
  BuildContext context,
  VagaEntity vaga, {
  double? distanciaMetros,
  ValueChanged<BuildContext>? onVerTodas,
}) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _VagaDetailSheet(
      vaga: vaga,
      distanciaMetros: distanciaMetros,
      onVerTodas: onVerTodas,
    ),
  );
}

class _VagaDetailSheet extends StatefulWidget {
  const _VagaDetailSheet({
    required this.vaga,
    this.distanciaMetros,
    this.onVerTodas,
  });
  final VagaEntity vaga;
  final double? distanciaMetros;
  final ValueChanged<BuildContext>? onVerTodas;

  @override
  State<_VagaDetailSheet> createState() => _VagaDetailSheetState();
}

class _VagaDetailSheetState extends State<_VagaDetailSheet> {
  bool _isLoading = false;
  final AgendamentoService _agendamentoService = AgendamentoService();

  Future<bool> _confirmar() async {
    final vaga = widget.vaga;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirmar turno'),
        content: Text(
          'Você se compromete a trabalhar em '
          '${vaga.restaurante?.nome ?? 'este restaurante'} '
          '${Fmt.dataRelativa(vaga.data).toLowerCase()}, '
          '${Fmt.intervalo(vaga.horaInicio, vaga.horaFim)}, '
          'por ${Fmt.moeda(vaga.valor)}.\n\n'
          'Se não puder ir, cancele com antecedência na aba Agenda.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Voltar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Confirmar'),
          ),
        ],
      ),
    );
    return ok == true;
  }

  Future<void> _handleSolicitar() async {
    if (!await _confirmar()) return;
    if (!mounted) return;
    setState(() => _isLoading = true);

    try {
      await _agendamentoService.createAgendamento(vagaId: widget.vaga.id!);

      if (!mounted) return;
      AppEvents.notificarDadosAlterados();
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Turno agendado! Veja os detalhes na aba Agenda.'),
          backgroundColor: _green,
        ),
      );
    } on AgendamentoConflitadoException catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      AppEvents.notificarDadosAlterados();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.message),
          backgroundColor: Colors.orange.shade700,
        ),
      );
    } on TokenException catch (e) {
      if (!mounted) return;
      await _sessaoExpirada(context, e.message);
    } on HttpException catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.message)));
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Erro inesperado. Tente novamente.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF1E2540) : Colors.white;
    final textPrimary = isDark ? Colors.white : const Color(0xFF0A0E1A);

    final vaga = widget.vaga;
    final podeCandidatar = vaga.podeAgendar;
    final endereco = vaga.restaurante?.enderecoResumido ?? '';
    final horas = vaga.duracaoHoras;

    return Container(
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.fromLTRB(
        24,
        12,
        24,
        24 + MediaQuery.of(context).padding.bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _SheetHandle(),
            const SizedBox(height: 20),

            // Restaurante + status
            if (vaga.restaurante != null) ...[
              Row(
                children: [
                  _RestaurantAvatar(name: vaga.restaurante!.nome),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          vaga.restaurante!.nome,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                            color: textPrimary,
                          ),
                        ),
                        Text(
                          widget.distanciaMetros != null
                              ? 'a ${Fmt.distancia(widget.distanciaMetros!)} de você'
                              : 'Restaurante',
                          style: const TextStyle(
                            color: _textSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  _VagaStatusChip(status: vaga.status),
                  const SizedBox(width: 8),
                  _IrButton(vaga: vaga),
                ],
              ),
              const SizedBox(height: 16),
              Divider(
                color: isDark
                    ? const Color(0xFF2A3050)
                    : const Color(0xFFE8EDF8),
              ),
              const SizedBox(height: 16),
            ],

            // Título
            Text(
              vaga.descricao,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: textPrimary,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 16),

            _ValorDestaque(
              label: 'Valor do turno',
              valor: vaga.valor,
              detalhe: horas > 0
                  ? '${horas.toStringAsFixed(horas % 1 == 0 ? 0 : 1).replaceAll('.', ',')}h · '
                        '${Fmt.moeda(vaga.valor / horas)}/h'
                  : null,
              isDark: isDark,
              textPrimary: textPrimary,
            ),
            const SizedBox(height: 12),

            Row(
              children: [
                Expanded(
                  child: _InfoTile(
                    icon: Icons.calendar_today_outlined,
                    label: Fmt.dataRelativa(vaga.data),
                    value: Fmt.data(vaga.data),
                    isDark: isDark,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _InfoTile(
                    icon: Icons.schedule_outlined,
                    label: 'Horário',
                    value: Fmt.intervalo(vaga.horaInicio, vaga.horaFim),
                    isDark: isDark,
                  ),
                ),
              ],
            ),
            if (endereco.isNotEmpty) ...[
              const SizedBox(height: 12),
              _InfoTile(
                icon: Icons.location_on_outlined,
                label: 'Endereço',
                value: endereco,
                isDark: isDark,
              ),
            ],
            const SizedBox(height: 24),

            // CTA
            if (podeCandidatar)
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _handleSolicitar,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _orange,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: _orange.withValues(alpha: 0.5),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 0,
                    textStyle: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          height: 22,
                          width: 22,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2.5,
                          ),
                        )
                      : const Text('Quero esta vaga'),
                ),
              )
            else
              _AvisoBox(
                icon: vaga.conflitoHorario
                    ? Icons.lock_clock
                    : Icons.lock_outline,
                texto: !vaga.isAberta
                    ? 'Esta vaga já foi preenchida.'
                    : vaga.jaComecou
                    ? 'Este turno já começou — não aceita mais candidatos.'
                    : 'Você já tem um turno nesse horário. Esta vaga fica '
                          'indisponível pra você só durante ele — as de outros '
                          'horários continuam livres.',
              ),
            const SizedBox(height: 4),
            Center(
              child: widget.onVerTodas != null
                  // Aberto pelo mapa: atalho pra lista completa. Fechar a
                  // ficha fica com o gesto de arrastar/voltar.
                  ? TextButton.icon(
                      onPressed: _isLoading
                          ? null
                          : () => widget.onVerTodas!(context),
                      icon: const Icon(Icons.list_alt, size: 18),
                      label: const Text('Ver todas as vagas'),
                    )
                  : TextButton(
                      onPressed: _isLoading
                          ? null
                          : () => Navigator.pop(context),
                      child: const Text(
                        'Fechar',
                        style: TextStyle(color: _textSecondary, fontSize: 13),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Tela de carregamento de localização ─────────────────────────────────────

class _LocationLoadingScreen extends StatelessWidget {
  const _LocationLoadingScreen();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: _surface,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: _navy.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.location_searching,
                size: 48,
                color: _navy,
              ),
            ),
            const SizedBox(height: 24),
            const CircularProgressIndicator(color: _orange),
            const SizedBox(height: 16),
            const Text(
              AppStrings.obtendoLocalizacao,
              style: TextStyle(color: _textSecondary, fontSize: 14),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Marker animado de localização do usuário ─────────────────────────────────

/// Bolinha do entregador. Pulsa 3 vezes ao abrir o mapa e quando a posição
/// muda — e depois fica parada. Um pulso infinito fazia o app desenhar
/// 60 frames/s com o mapa parado (bateria e aquecimento à toa).
class _LocationMarker extends StatefulWidget {
  const _LocationMarker({required this.posicao});

  final LatLng posicao;

  @override
  State<_LocationMarker> createState() => _LocationMarkerState();
}

class _LocationMarkerState extends State<_LocationMarker>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;
  late final Animation<double> _opacity;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    );
    _scale = Tween<double>(
      begin: 0.4,
      end: 2.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));
    _opacity = Tween<double>(
      begin: 0.6,
      end: 0.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));
  }

  bool? _semAnimacao;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final primeiraVez = _semAnimacao == null;
    _semAnimacao = MediaQuery.disableAnimationsOf(context);
    if (_semAnimacao!) {
      _controller.value = 1; // pulso invisível (opacidade 0)
    } else if (primeiraVez) {
      _pulsar();
    }
  }

  @override
  void didUpdateWidget(_LocationMarker old) {
    super.didUpdateWidget(old);
    if (old.posicao != widget.posicao) _pulsar();
  }

  void _pulsar() {
    if (_semAnimacao ?? false) return;
    _controller.repeat(count: 3);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // RepaintBoundary: o pulso roda sem parar (60 frames/s). Sem o isolamento,
    // cada frame redesenhava o mapa inteiro (tiles + todos os pins) mesmo com
    // o mapa parado. Agora só este círculo é redesenhado.
    return RepaintBoundary(
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Escala e opacidade sem reconstruir widgets a cada frame.
          ScaleTransition(
            scale: _scale,
            child: FadeTransition(
              opacity: _opacity,
              child: Container(
                width: 36,
                height: 36,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.blue,
                ),
              ),
            ),
          ),
          // Bolinha azul com a motinha do entregador.
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.blue.shade600,
              border: Border.all(color: Colors.white, width: 3),
              boxShadow: const [
                BoxShadow(
                  color: Colors.black26,
                  blurRadius: 6,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: const Icon(Icons.two_wheeler, color: Colors.white, size: 17),
          ),
        ],
      ),
    );
  }
}

// ─── Status bar superior (overlay do mapa) ────────────────────────────────────

/// Marca no topo do mapa. A contagem de vagas fica no painel de baixo.
class _TopStatusBar extends StatelessWidget {
  const _TopStatusBar();

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.black.withValues(alpha: 0.55), Colors.transparent],
        ),
      ),
      padding: EdgeInsets.fromLTRB(16, topPadding + 10, 16, 28),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: _navy.withValues(alpha: 0.9),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text(
              AppStrings.appNomeDisplay,
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 13,
                letterSpacing: -0.2,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Vagas Tab (entregador) ──────────────────────────────────────────────────

enum _FiltroVagas { todas, hoje, amanha, perto }

/// Ordenação da lista de vagas (combina com o filtro de data/distância).
enum _OrdemVagas {
  padrao('Padrão', 'Pela data do turno', Icons.event_outlined),
  maisPerto(
    'Mais próximas',
    'Menor distância primeiro',
    Icons.near_me_outlined,
  ),
  maisLonge('Mais longe', 'Maior distância primeiro', Icons.explore_outlined),
  maiorValor(
    'Valor maior',
    'Turnos que pagam mais primeiro',
    Icons.trending_up,
  ),
  menorValor(
    'Valor menor',
    'Turnos que pagam menos primeiro',
    Icons.trending_down,
  );

  const _OrdemVagas(this.titulo, this.descricao, this.icone);
  final String titulo;
  final String descricao;
  final IconData icone;

  bool get precisaLocalizacao =>
      this == _OrdemVagas.maisPerto || this == _OrdemVagas.maisLonge;
}

class _VagasTab extends StatefulWidget {
  const _VagasTab();

  @override
  State<_VagasTab> createState() => _VagasTabState();
}

class _VagasTabState extends State<_VagasTab> {
  static const double _raioPertoMetros = 5000;

  final VagasService _vagasService = VagasService();
  final AgendamentoService _agendamentoService = AgendamentoService();
  List<VagaEntity> _vagas = [];
  Position? _posicao;
  bool _isLoading = true;
  String? _errorMessage;
  _FiltroVagas _filtro = _FiltroVagas.todas;
  _OrdemVagas _ordem = _OrdemVagas.padrao;

  /// Vagas com choque de horário ficam recolhidas no fim da lista.
  bool _verIndisponiveis = false;

  @override
  void initState() {
    super.initState();
    _loadVagas();
    _loadPosicao();
    AppEvents.dadosAlterados.addListener(_loadVagas);
  }

  @override
  void dispose() {
    AppEvents.dadosAlterados.removeListener(_loadVagas);
    super.dispose();
  }

  Future<void> _loadPosicao() async {
    final r = await const LocationService().obterPosicaoAtual(precisao: false);
    if (mounted && r.sucesso) setState(() => _posicao = r.posicao);
  }

  Future<void> _loadVagas() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final dados = await _carregarDadosEntregador(
        _vagasService,
        _agendamentoService,
      );
      if (!mounted) return;
      setState(() {
        _vagas = dados.vagas;
        _isLoading = false;
      });
    } on TokenException catch (e) {
      if (mounted) await _sessaoExpirada(context, e.message);
    } on HttpException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.message;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Não foi possível carregar as vagas.';
        _isLoading = false;
      });
    }
  }

  List<VagaEntity> get _vagasFiltradas {
    final hoje = DateTime.now();
    final amanha = hoje.add(const Duration(days: 1));
    bool mesmoDia(DateTime a, DateTime b) =>
        a.year == b.year && a.month == b.month && a.day == b.day;

    final filtradas = switch (_filtro) {
      _FiltroVagas.todas => [..._vagas],
      _FiltroVagas.hoje => _vagas.where((v) => mesmoDia(v.data, hoje)).toList(),
      _FiltroVagas.amanha =>
        _vagas.where((v) => mesmoDia(v.data, amanha)).toList(),
      _FiltroVagas.perto => _vagas.where((v) {
        final d = _distanciaAte(_posicao, v);
        return d != null && d <= _raioPertoMetros;
      }).toList(),
    };
    return _ordenar(filtradas);
  }

  /// Aplica a ordem escolhida. Com uma ordem ativa, as vagas que o
  /// entregador não pode pegar (choque de horário) vão pro fim da lista.
  /// "Até 5 km" sem ordem explícita continua mostrando as mais perto antes.
  _OrdemVagas get _ordemEfetiva =>
      _ordem == _OrdemVagas.padrao && _filtro == _FiltroVagas.perto
      ? _OrdemVagas.maisPerto
      : _ordem;

  List<VagaEntity> _ordenar(List<VagaEntity> lista) {
    final ordem = _ordemEfetiva;
    // Padrão: cronológica (a lista é separada por dia).
    if (ordem == _OrdemVagas.padrao) {
      return lista..sort((a, b) => a.inicio.compareTo(b.inicio));
    }

    // Sem distância conhecida vai pro fim nas duas ordens por distância.
    double dist(VagaEntity v, {required bool crescente}) =>
        _distanciaAte(_posicao, v) ??
        (crescente ? double.infinity : double.negativeInfinity);

    int criterio(VagaEntity a, VagaEntity b) => switch (ordem) {
      _OrdemVagas.maisPerto => dist(
        a,
        crescente: true,
      ).compareTo(dist(b, crescente: true)),
      _OrdemVagas.maisLonge => dist(
        b,
        crescente: false,
      ).compareTo(dist(a, crescente: false)),
      _OrdemVagas.maiorValor => b.valor.compareTo(a.valor),
      _OrdemVagas.menorValor => a.valor.compareTo(b.valor),
      _OrdemVagas.padrao => 0,
    };

    return lista..sort((a, b) {
      final livre = (b.podeAgendar ? 1 : 0).compareTo(a.podeAgendar ? 1 : 0);
      if (livre != 0) return livre;
      final c = criterio(a, b);
      // Empate (mesmo valor/distância): o turno que começa antes primeiro.
      return c != 0 ? c : a.inicio.compareTo(b.inicio);
    });
  }

  @override
  Widget build(BuildContext context) {
    final navHeight = 64 + 12 + MediaQuery.of(context).padding.bottom;

    return Column(
      children: [
        _TabHeader(
          titulo: 'Vagas abertas',
          subtitulo: 'Turnos em restaurantes da sua região',
        ),
        _FiltroChips<_FiltroVagas>(
          valor: _filtro,
          opcoes: {
            _FiltroVagas.todas: 'Todas',
            _FiltroVagas.hoje: 'Hoje',
            _FiltroVagas.amanha: 'Amanhã',
            if (_posicao != null) _FiltroVagas.perto: 'Até 5 km',
          },
          onChanged: (f) => setState(() => _filtro = f),
        ),
        if (!_isLoading && _errorMessage == null) _buildBarraOrdem(),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _loadVagas,
            color: _orange,
            child: _buildContent(navHeight),
          ),
        ),
      ],
    );
  }

  /// "12 vagas · [⇅ Ordenar: Valor maior]".
  Widget _buildBarraOrdem() {
    final qtd = _vagasFiltradas.where((v) => !v.conflitoHorario).length;
    final ativa = _ordem != _OrdemVagas.padrao;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 12, 0),
      child: Row(
        children: [
          Expanded(
            child: Text(
              qtd == 1 ? '1 vaga' : '$qtd vagas',
              style: const TextStyle(
                color: _textSecondary,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          // Menu suspenso pequeno, preso ao botão (não sobe tela por cima).
          PopupMenuButton<_OrdemVagas>(
            initialValue: _ordem,
            onSelected: (o) => setState(() => _ordem = o),
            tooltip: 'Ordenar vagas',
            position: PopupMenuPosition.under,
            offset: const Offset(0, 4),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            itemBuilder: (_) => [
              for (final o in _OrdemVagas.values)
                PopupMenuItem(
                  value: o,
                  height: 44,
                  enabled: !(o.precisaLocalizacao && _posicao == null),
                  child: Row(
                    children: [
                      Icon(
                        o.icone,
                        size: 18,
                        color: o == _ordem ? _orange : _textSecondary,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          o.titulo,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: o == _ordem
                                ? FontWeight.w800
                                : FontWeight.w500,
                            color: o == _ordem ? _orange : null,
                          ),
                        ),
                      ),
                      if (o == _ordem)
                        const Icon(Icons.check, size: 18, color: _orange),
                    ],
                  ),
                ),
            ],
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    ativa ? _ordem.icone : Icons.swap_vert,
                    size: 18,
                    color: ativa ? _orange : _textSecondary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    ativa ? _ordem.titulo : 'Ordenar',
                    style: TextStyle(
                      color: ativa ? _orange : _textSecondary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Icon(
                    Icons.arrow_drop_down,
                    size: 20,
                    color: ativa ? _orange : _textSecondary,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(double navHeight) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator(color: _orange));
    }
    if (_errorMessage != null) {
      return _EstadoErro(mensagem: _errorMessage!, onRetry: _loadVagas);
    }
    final vagas = _vagasFiltradas;
    if (vagas.isEmpty) {
      return _EstadoVazio(
        icon: Icons.work_off_outlined,
        titulo: _vagas.isEmpty
            ? 'Nenhuma vaga aberta no momento'
            : 'Nenhuma vaga com esse filtro',
        subtitulo: 'Puxe para baixo para atualizar',
      );
    }

    final livres = [
      for (final v in vagas)
        if (!v.conflitoHorario) v,
    ];
    final bloqueadas = [
      for (final v in vagas)
        if (v.conflitoHorario) v,
    ];
    // Na ordem padrão (cronológica) a lista ganha um cabeçalho por dia.
    final porDia = _ordemEfetiva == _OrdemVagas.padrao;
    final porDiaQtd = <DateTime, int>{};
    for (final v in livres) {
      final d = DateUtils.dateOnly(v.data);
      porDiaQtd[d] = (porDiaQtd[d] ?? 0) + 1;
    }
    // Só indisponíveis: não faz sentido esconder tudo.
    final expandir = _verIndisponiveis || livres.isEmpty;

    // Itens: DateTime = cabeçalho do dia, VagaEntity = card,
    // _ResumoIndisponiveis = botão que mostra/esconde as bloqueadas.
    final itens = <Object>[];
    DateTime? diaAtual;
    for (final v in livres) {
      final dia = DateUtils.dateOnly(v.data);
      if (porDia && dia != diaAtual) {
        diaAtual = dia;
        itens.add(dia);
      }
      itens.add(v);
    }
    if (bloqueadas.isNotEmpty) {
      if (livres.isNotEmpty) itens.add(const _ResumoIndisponiveis());
      if (expandir) itens.addAll(bloqueadas);
    }

    return ListView.builder(
      padding: EdgeInsets.fromLTRB(16, 4, 16, navHeight + 16),
      itemCount: itens.length,
      itemBuilder: (context, index) {
        final item = itens[index];
        if (item is DateTime) {
          return _CabecalhoDia(
            dia: item,
            quantidade: porDiaQtd[item] ?? 0,
            primeiro: index == 0,
          );
        }
        if (item is _ResumoIndisponiveis) {
          return _BotaoIndisponiveis(
            quantidade: bloqueadas.length,
            aberto: expandir,
            onTap: () => setState(() => _verIndisponiveis = !_verIndisponiveis),
          );
        }
        final vaga = item as VagaEntity;
        final dist = _distanciaAte(_posicao, vaga);
        return _VagaCard(
          vaga: vaga,
          distanciaMetros: dist,
          // O dia já está no cabeçalho.
          mostrarData: !(porDia && !vaga.conflitoHorario),
          onTap: () => _showVagaSheet(context, vaga, distanciaMetros: dist),
        );
      },
    );
  }
}

/// Marcador do item "N indisponíveis" na lista de vagas.
class _ResumoIndisponiveis {
  const _ResumoIndisponiveis();
}

/// "HOJE ········ 3 turnos"
class _CabecalhoDia extends StatelessWidget {
  const _CabecalhoDia({
    required this.dia,
    required this.quantidade,
    required this.primeiro,
  });

  final DateTime dia;
  final int quantidade;
  final bool primeiro;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: EdgeInsets.fromLTRB(4, primeiro ? 4 : 14, 4, 8),
      child: Row(
        children: [
          Text(
            Fmt.dataRelativa(dia),
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.2,
              color: isDark ? Colors.white : _navy,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Divider(
              color: isDark ? const Color(0xFF2A3050) : const Color(0xFFE2E7F2),
            ),
          ),
          const SizedBox(width: 10),
          Text(
            quantidade == 1 ? '1 turno' : '$quantidade turnos',
            style: const TextStyle(
              fontSize: 12,
              color: _textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// "🔒 3 vagas indisponíveis · choque com seus turnos  ⌄"
class _BotaoIndisponiveis extends StatelessWidget {
  const _BotaoIndisponiveis({
    required this.quantidade,
    required this.aberto,
    required this.onTap,
  });

  final int quantidade;
  final bool aberto;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 10),
      child: Material(
        color: isDark ? const Color(0xFF181E33) : const Color(0xFFF1F4FA),
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                const Icon(Icons.lock_clock, size: 18, color: _textSecondary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: quantidade == 1
                              ? '1 vaga indisponível'
                              : '$quantidade vagas indisponíveis',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const TextSpan(text: ' · choque com seus turnos'),
                      ],
                    ),
                    style: const TextStyle(fontSize: 13, color: _textSecondary),
                  ),
                ),
                Icon(
                  aberto ? Icons.expand_less : Icons.expand_more,
                  color: _textSecondary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─── Minhas Vagas Tab (Restaurante) ────────────────────────────────────────────
//
// CRUD das vagas do próprio restaurante. Localização (lat/lng) nunca é
// pedida aqui — o backend sempre usa o endereço já cadastrado do
// restaurante autenticado, então o formulário só coleta descrição, valor,
// data e horário.

enum _FiltroMinhasVagas { proximas, abertas, preenchidas, encerradas }

/// Traduz erros conhecidos do backend ao criar/editar vaga.
String _traduzirErroVaga(String msg) {
  if (msg.toLowerCase().contains('not approved')) {
    return 'Seu cadastro ainda está em análise. Você poderá publicar vagas '
        'assim que ele for aprovado.';
  }
  return msg;
}

/// Abre o formulário de nova vaga. Usado pelo FAB da aba Vagas e pelo
/// atalho do painel Início. [modelo] pré-preenche (ação "Duplicar").
Future<bool> _abrirFormVaga(
  BuildContext context, {
  VagaEntity? editar,
  VagaEntity? modelo,
}) async {
  final ok = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _VagaFormSheet(
      vagasService: VagasService(),
      vagaParaEditar: editar,
      modelo: modelo,
    ),
  );
  if (ok == true) AppEvents.notificarDadosAlterados();
  return ok == true;
}

class _MinhasVagasTab extends StatefulWidget {
  const _MinhasVagasTab();

  @override
  State<_MinhasVagasTab> createState() => _MinhasVagasTabState();
}

class _MinhasVagasTabState extends State<_MinhasVagasTab> {
  final VagasService _vagasService = VagasService();
  List<VagaEntity> _vagas = [];
  bool _isLoading = true;
  String? _errorMessage;
  bool? _aprovado;
  _FiltroMinhasVagas _filtro = _FiltroMinhasVagas.proximas;

  @override
  void initState() {
    super.initState();
    _loadVagas();
    AppEvents.dadosAlterados.addListener(_loadVagas);
  }

  @override
  void dispose() {
    AppEvents.dadosAlterados.removeListener(_loadVagas);
    super.dispose();
  }

  Future<void> _loadVagas() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final vagas = await _vagasService.getMinhasVagas();
      final aprovado = await AuthStorage().getRestauranteAprovado();
      if (!mounted) return;
      setState(() {
        _vagas = vagas..sort((a, b) => a.inicio.compareTo(b.inicio));
        _aprovado = aprovado;
        _isLoading = false;
      });
    } on TokenException catch (e) {
      if (mounted) await _sessaoExpirada(context, e.message);
    } on HttpException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.message;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Não foi possível carregar suas vagas.';
        _isLoading = false;
      });
    }
  }

  List<VagaEntity> get _vagasFiltradas {
    switch (_filtro) {
      case _FiltroMinhasVagas.proximas:
        return _vagas.where((v) => !v.jaTerminou).toList();
      case _FiltroMinhasVagas.abertas:
        return _vagas.where((v) => v.isAberta && !v.jaComecou).toList();
      case _FiltroMinhasVagas.preenchidas:
        return _vagas
            .where((v) => v.statusNormalizado == VagaStatus.confirmada)
            .toList();
      case _FiltroMinhasVagas.encerradas:
        return _vagas.where((v) => v.jaTerminou).toList().reversed.toList();
    }
  }

  Future<void> _openDetail(VagaEntity vaga) async {
    await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) =>
          _MinhaVagaDetailSheet(vaga: vaga, vagasService: _vagasService),
    );
  }

  @override
  Widget build(BuildContext context) {
    final navHeight = 64 + 12 + MediaQuery.of(context).padding.bottom;

    return Stack(
      children: [
        Column(
          children: [
            _TabHeader(
              titulo: 'Minhas vagas',
              subtitulo: 'Publique e gerencie os turnos do seu restaurante',
            ),
            if (_aprovado == false)
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: _AprovacaoBanner(),
              ),
            _FiltroChips<_FiltroMinhasVagas>(
              valor: _filtro,
              opcoes: const {
                _FiltroMinhasVagas.proximas: 'Próximas',
                _FiltroMinhasVagas.abertas: 'Abertas',
                _FiltroMinhasVagas.preenchidas: 'Preenchidas',
                _FiltroMinhasVagas.encerradas: 'Encerradas',
              },
              onChanged: (f) => setState(() => _filtro = f),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _loadVagas,
                color: _orange,
                child: _buildContent(navHeight),
              ),
            ),
          ],
        ),

        // ── FAB "Nova vaga" (acima da navbar flutuante) ──
        Positioned(
          right: 20,
          bottom: navHeight + 16,
          child: FloatingActionButton.extended(
            heroTag: 'nova_vaga_fab',
            onPressed: () => _abrirFormVaga(context),
            backgroundColor: _orange,
            icon: const Icon(Icons.add, color: Colors.white),
            label: const Text(
              'Nova vaga',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildContent(double navHeight) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator(color: _orange));
    }
    if (_errorMessage != null) {
      return _EstadoErro(mensagem: _errorMessage!, onRetry: _loadVagas);
    }
    final vagas = _vagasFiltradas;
    if (vagas.isEmpty) {
      return _EstadoVazio(
        icon: Icons.work_outline,
        titulo: _vagas.isEmpty
            ? 'Nenhuma vaga publicada'
            : 'Nada por aqui com esse filtro',
        subtitulo: _vagas.isEmpty
            ? 'Toque em "Nova vaga" para publicar seu primeiro turno.'
            : null,
      );
    }
    return ListView.builder(
      padding: EdgeInsets.fromLTRB(16, 8, 16, navHeight + 80),
      itemCount: vagas.length,
      itemBuilder: (context, index) {
        final vaga = vagas[index];
        return _MinhaVagaCard(vaga: vaga, onTap: () => _openDetail(vaga));
      },
    );
  }
}

class _MinhaVagaCard extends StatelessWidget {
  const _MinhaVagaCard({required this.vaga, required this.onTap});

  final VagaEntity vaga;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final cardColor = isDark ? const Color(0xFF1E2540) : Colors.white;
    final borderColor = isDark
        ? const Color(0xFF2A3050)
        : const Color(0xFFE8EDF8);
    final textPrimary = isDark ? Colors.white : const Color(0xFF0A0E1A);

    return GestureDetector(
      onTap: onTap,
      child: Opacity(
        opacity: vaga.jaTerminou ? 0.65 : 1,
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: borderColor),
            boxShadow: isDark
                ? null
                : [
                    BoxShadow(
                      color: _navy.withValues(alpha: 0.06),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      vaga.descricao,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        color: textPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  _VagaStatusChip(status: vaga.status, vaga: vaga),
                ],
              ),
              const SizedBox(height: 12),
              Divider(color: borderColor, height: 1),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Icon(
                    Icons.calendar_today_outlined,
                    size: 14,
                    color: _textSecondary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    Fmt.dataRelativa(vaga.data),
                    style: const TextStyle(fontSize: 12, color: _textSecondary),
                  ),
                  const SizedBox(width: 16),
                  const Icon(
                    Icons.schedule_outlined,
                    size: 14,
                    color: _textSecondary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    Fmt.intervalo(vaga.horaInicio, vaga.horaFim),
                    style: const TextStyle(fontSize: 12, color: _textSecondary),
                  ),
                  const Spacer(),
                  Text(
                    Fmt.moeda(vaga.valor),
                    style: const TextStyle(
                      color: _orange,
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _VagaStatusChip extends StatelessWidget {
  const _VagaStatusChip({required this.status, this.vaga});

  final String status;

  /// Quando informado, considera também o horário: uma vaga ABERTA cujo
  /// turno já passou aparece como "Expirada" (ninguém pegou).
  final VagaEntity? vaga;

  ({String label, Color color}) get _info {
    final s = status.trim().toUpperCase();
    if (s == VagaStatus.aberta && (vaga?.jaComecou ?? false)) {
      return (label: 'Expirada', color: _textSecondary);
    }
    switch (s) {
      case VagaStatus.aberta:
        return (label: 'Aberta', color: _green);
      case VagaStatus.confirmada:
        return (label: 'Preenchida', color: _navyChip);
      case VagaStatus.concluida:
        return (label: 'Concluída', color: _textSecondary);
      case VagaStatus.cancelada:
        return (label: 'Cancelada', color: Colors.red.shade400);
      default:
        return (
          label: s.isEmpty ? 'Sem status' : status,
          color: _textSecondary,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final info = _info;
    return _Pill(label: info.label, color: info.color);
  }
}

/// Bottom sheet de detalhes de uma vaga própria, com ações de
/// Editar/Excluir — só disponíveis enquanto a vaga estiver ABERTA (regra do
/// backend: uma vez preenchida por um entregador, fica congelada) — e
/// Duplicar, que cria uma nova vaga a partir desta.
class _MinhaVagaDetailSheet extends StatefulWidget {
  const _MinhaVagaDetailSheet({required this.vaga, required this.vagasService});

  final VagaEntity vaga;
  final VagasService vagasService;

  @override
  State<_MinhaVagaDetailSheet> createState() => _MinhaVagaDetailSheetState();
}

class _MinhaVagaDetailSheetState extends State<_MinhaVagaDetailSheet> {
  bool _isDeleting = false;

  bool get _editavel => widget.vaga.isAberta && !widget.vaga.jaComecou;

  Future<void> _editar() async {
    final ok = await _abrirFormVaga(context, editar: widget.vaga);
    if (ok && mounted) Navigator.pop(context, true);
  }

  Future<void> _duplicar() async {
    final ok = await _abrirFormVaga(context, modelo: widget.vaga);
    if (ok && mounted) Navigator.pop(context, true);
  }

  Future<void> _excluir() async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Excluir vaga'),
        content: const Text(
          'Tem certeza que deseja excluir esta vaga? Essa ação não pode ser desfeita.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Excluir', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (confirmar != true) return;

    setState(() => _isDeleting = true);

    try {
      await widget.vagasService.deleteVaga(widget.vaga.id!);
      if (!mounted) return;
      AppEvents.notificarDadosAlterados();
      Navigator.pop(context, true);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Vaga excluída.')));
    } on TokenException catch (e) {
      if (mounted) await _sessaoExpirada(context, e.message);
    } on HttpException catch (e) {
      if (!mounted) return;
      setState(() => _isDeleting = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.message)));
    } catch (_) {
      if (!mounted) return;
      setState(() => _isDeleting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Erro inesperado. Tente novamente.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF1E2540) : Colors.white;
    final textPrimary = isDark ? Colors.white : const Color(0xFF0A0E1A);

    final vaga = widget.vaga;
    final preenchida = vaga.statusNormalizado == VagaStatus.confirmada;

    return Container(
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.fromLTRB(
        24,
        12,
        24,
        24 + MediaQuery.of(context).padding.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SheetHandle(),
          const SizedBox(height: 20),

          Row(
            children: [
              Expanded(
                child: Text(
                  vaga.descricao,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: textPrimary,
                    letterSpacing: -0.3,
                  ),
                ),
              ),
              _VagaStatusChip(status: vaga.status, vaga: vaga),
            ],
          ),
          const SizedBox(height: 16),

          _ValorDestaque(
            label: 'Valor do turno',
            valor: vaga.valor,
            isDark: isDark,
            textPrimary: textPrimary,
          ),
          const SizedBox(height: 12),

          Row(
            children: [
              Expanded(
                child: _InfoTile(
                  icon: Icons.calendar_today_outlined,
                  label: Fmt.dataRelativa(vaga.data),
                  value: Fmt.data(vaga.data),
                  isDark: isDark,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _InfoTile(
                  icon: Icons.schedule_outlined,
                  label: 'Horário',
                  value: Fmt.intervalo(vaga.horaInicio, vaga.horaFim),
                  isDark: isDark,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          if (_editavel)
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _isDeleting ? null : _editar,
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: const Text('Editar'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: isDark ? Colors.white : _navy,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _isDeleting ? null : _excluir,
                    icon: _isDeleting
                        ? const SizedBox(
                            height: 16,
                            width: 16,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : const Icon(Icons.delete_outline, size: 18),
                    label: const Text('Excluir'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red.shade500,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
              ],
            )
          else
            _AvisoBox(
              icon: preenchida ? Icons.groups_outlined : Icons.lock_outline,
              texto: preenchida
                  ? 'Vaga preenchida por um entregador. Veja quem vem na aba Escala.'
                  : 'O horário deste turno já passou — não pode mais ser editado.',
            ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: TextButton.icon(
              onPressed: _isDeleting ? null : _duplicar,
              icon: const Icon(Icons.copy_outlined, size: 18),
              label: const Text('Duplicar para outro dia'),
            ),
          ),
          Center(
            child: TextButton(
              onPressed: _isDeleting ? null : () => Navigator.pop(context),
              child: const Text(
                'Fechar',
                style: TextStyle(color: _textSecondary, fontSize: 13),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Formulário de criar/editar vaga. Sem campos de latitude/longitude — a
/// localização é sempre a do endereço já cadastrado do restaurante,
/// aplicada automaticamente pelo backend.
class _VagaFormSheet extends StatefulWidget {
  const _VagaFormSheet({
    required this.vagasService,
    this.vagaParaEditar,
    this.modelo,
  });

  final VagasService vagasService;
  final VagaEntity? vagaParaEditar;

  /// Vaga usada como base pra "Duplicar": copia descrição, valor e
  /// horários, mas deixa a data em branco.
  final VagaEntity? modelo;

  @override
  State<_VagaFormSheet> createState() => _VagaFormSheetState();
}

class _VagaFormSheetState extends State<_VagaFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _descricaoController;
  late final TextEditingController _valorController;
  DateTime? _data;
  TimeOfDay? _horaInicio;
  TimeOfDay? _horaFim;
  bool _isSaving = false;

  bool get _isEditing => widget.vagaParaEditar != null;

  @override
  void initState() {
    super.initState();
    final base = widget.vagaParaEditar ?? widget.modelo;
    _descricaoController = TextEditingController(text: base?.descricao ?? '');
    _valorController = TextEditingController(
      text: base != null
          ? base.valor.toStringAsFixed(2).replaceAll('.', ',')
          : '',
    );
    _data = widget.vagaParaEditar?.data;
    if (base != null) {
      _horaInicio = _parseTimeOfDay(base.horaInicio);
      _horaFim = _parseTimeOfDay(base.horaFim);
    }
  }

  TimeOfDay _parseTimeOfDay(String hhmmss) {
    final parts = hhmmss.split(':');
    return TimeOfDay(
      hour: int.tryParse(parts[0]) ?? 0,
      minute: parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0,
    );
  }

  String _formatTimeOfDay(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}:00';

  @override
  void dispose() {
    _descricaoController.dispose();
    _valorController.dispose();
    super.dispose();
  }

  Future<void> _pickData() async {
    final now = DateTime.now();
    final hoje = DateTime(now.year, now.month, now.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: _data != null && !_data!.isBefore(hoje) ? _data! : hoje,
      firstDate: hoje,
      lastDate: hoje.add(const Duration(days: 365)),
    );
    if (picked != null) setState(() => _data = picked);
  }

  Future<void> _pickHoraInicio() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _horaInicio ?? const TimeOfDay(hour: 11, minute: 0),
    );
    if (picked != null) setState(() => _horaInicio = picked);
  }

  Future<void> _pickHoraFim() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _horaFim ?? const TimeOfDay(hour: 15, minute: 0),
    );
    if (picked != null) setState(() => _horaFim = picked);
  }

  void _aviso(String msg) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_data == null || _horaInicio == null || _horaFim == null) {
      _aviso('Preencha data, horário de início e fim.');
      return;
    }

    // "1.234,50" ou "80,00" (padrão BR) → troca vírgula por ponto e remove
    // separador de milhar; "80.00" sem vírgula é lido como está.
    final texto = _valorController.text.trim();
    final valor = double.tryParse(
      texto.contains(',')
          ? texto.replaceAll('.', '').replaceAll(',', '.')
          : texto,
    );
    if (valor == null || valor <= 0) {
      _aviso('Informe um valor maior que zero.');
      return;
    }

    final inicioMin = _horaInicio!.hour * 60 + _horaInicio!.minute;
    final fimMin = _horaFim!.hour * 60 + _horaFim!.minute;
    if (inicioMin == fimMin) {
      _aviso('O horário de fim deve ser diferente do início.');
      return;
    }

    final inicio = DateTime(
      _data!.year,
      _data!.month,
      _data!.day,
      _horaInicio!.hour,
      _horaInicio!.minute,
    );
    if (inicio.isBefore(DateTime.now())) {
      _aviso('O turno precisa começar no futuro.');
      return;
    }

    setState(() => _isSaving = true);

    try {
      if (_isEditing) {
        await widget.vagasService.updateVaga(
          id: widget.vagaParaEditar!.id!,
          descricao: _descricaoController.text.trim(),
          valor: valor,
          data: _data!,
          horaInicio: _formatTimeOfDay(_horaInicio!),
          horaFim: _formatTimeOfDay(_horaFim!),
        );
      } else {
        await widget.vagasService.createVaga(
          descricao: _descricaoController.text.trim(),
          valor: valor,
          data: _data!,
          horaInicio: _formatTimeOfDay(_horaInicio!),
          horaFim: _formatTimeOfDay(_horaFim!),
        );
      }
      if (!mounted) return;
      Navigator.pop(context, true);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEditing
                ? 'Vaga atualizada!'
                : 'Vaga publicada! Entregadores já podem vê-la.',
          ),
          backgroundColor: _green,
        ),
      );
    } on TokenException catch (e) {
      if (mounted) await _sessaoExpirada(context, e.message);
    } on HttpException catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      if (e.message.toLowerCase().contains('not approved')) {
        await AuthStorage().saveRestauranteAprovado(false);
        AppEvents.notificarDadosAlterados();
      }
      if (!mounted) return;
      _aviso(_traduzirErroVaga(e.message));
    } catch (_) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      _aviso('Erro inesperado. Tente novamente.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF1E2540) : Colors.white;
    final textPrimary = isDark ? Colors.white : const Color(0xFF0A0E1A);

    final titulo = _isEditing
        ? 'Editar vaga'
        : (widget.modelo != null ? 'Duplicar vaga' : 'Nova vaga');

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        padding: EdgeInsets.fromLTRB(
          24,
          12,
          24,
          24 + MediaQuery.of(context).padding.bottom,
        ),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _SheetHandle(),
                const SizedBox(height: 20),
                Text(
                  titulo,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: textPrimary,
                    letterSpacing: -0.3,
                  ),
                ),
                if (widget.modelo != null) ...[
                  const SizedBox(height: 4),
                  const Text(
                    'Escolha a nova data — o resto foi copiado.',
                    style: TextStyle(fontSize: 12, color: _textSecondary),
                  ),
                ],
                const SizedBox(height: 20),

                TextFormField(
                  controller: _descricaoController,
                  decoration: const InputDecoration(
                    labelText: 'Descrição do turno',
                    hintText: 'Ex: Entregador para o almoço',
                  ),
                  textCapitalization: TextCapitalization.sentences,
                  maxLength: 120,
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Informe a descrição'
                      : null,
                ),
                const SizedBox(height: 6),

                TextFormField(
                  controller: _valorController,
                  decoration: const InputDecoration(
                    labelText: 'Valor do turno (R\$)',
                    hintText: 'Ex: 80,00',
                  ),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Informe o valor'
                      : null,
                ),
                const SizedBox(height: 14),

                _PickerTile(
                  label: 'Data',
                  value: _data == null
                      ? 'Selecionar'
                      : '${Fmt.dataRelativa(_data!)} · ${Fmt.data(_data!)}',
                  icon: Icons.calendar_today_outlined,
                  isDark: isDark,
                  onTap: _pickData,
                ),
                const SizedBox(height: 10),

                Row(
                  children: [
                    Expanded(
                      child: _PickerTile(
                        label: 'Início',
                        value: _horaInicio == null
                            ? 'Selecionar'
                            : _horaInicio!.format(context),
                        icon: Icons.schedule_outlined,
                        isDark: isDark,
                        onTap: _pickHoraInicio,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _PickerTile(
                        label: 'Fim',
                        value: _horaFim == null
                            ? 'Selecionar'
                            : _horaFim!.format(context),
                        icon: Icons.schedule_outlined,
                        isDark: isDark,
                        onTap: _pickHoraFim,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _isSaving ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _orange,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: _orange.withValues(alpha: 0.5),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      elevation: 0,
                      textStyle: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    child: _isSaving
                        ? const SizedBox(
                            height: 22,
                            width: 22,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2.5,
                            ),
                          )
                        : Text(
                            _isEditing ? 'Salvar alterações' : 'Publicar vaga',
                          ),
                  ),
                ),
                const SizedBox(height: 4),
                Center(
                  child: TextButton(
                    onPressed: _isSaving
                        ? null
                        : () => Navigator.pop(context, false),
                    child: const Text(
                      'Cancelar',
                      style: TextStyle(color: _textSecondary, fontSize: 13),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Campo tocável que abre um date/time picker — usado pra Data/Início/Fim
/// no formulário de vaga.
class _PickerTile extends StatelessWidget {
  const _PickerTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.isDark,
    required this.onTap,
  });

  final String label;
  final String value;
  final IconData icon;
  final bool isDark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textPrimary = isDark ? Colors.white : const Color(0xFF0A0E1A);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF252B3E) : const Color(0xFFF5F7FF),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(icon, size: 16, color: _textSecondary),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(fontSize: 10, color: _textSecondary),
                  ),
                  Text(
                    value,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: textPrimary,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Agenda Tab (entregador) ─────────────────────────────────────────────────

class _AgendamentosTab extends StatefulWidget {
  const _AgendamentosTab();

  @override
  State<_AgendamentosTab> createState() => _AgendamentosTabState();
}

class _AgendamentosTabState extends State<_AgendamentosTab> {
  final AgendamentoService _agendamentoService = AgendamentoService();
  List<AgendamentoEntity> _agendamentos = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadAgendamentos();
    AppEvents.dadosAlterados.addListener(_loadAgendamentos);
  }

  @override
  void dispose() {
    AppEvents.dadosAlterados.removeListener(_loadAgendamentos);
    super.dispose();
  }

  Future<void> _loadAgendamentos() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final agendamentos = await _agendamentoService.getAgendamentos();
      if (!mounted) return;
      setState(() {
        _agendamentos = agendamentos;
        _isLoading = false;
      });
      _turnosProximos.value = agendamentos.where((a) => a.isProximo).length;
    } on TokenException catch (e) {
      if (mounted) await _sessaoExpirada(context, e.message);
    } on HttpException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.message;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Não foi possível carregar sua agenda.';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final navHeight = 64 + 12 + MediaQuery.of(context).padding.bottom;

    return Column(
      children: [
        _TabHeader(titulo: 'Minha agenda', subtitulo: 'Seus turnos agendados'),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _loadAgendamentos,
            color: _orange,
            child: _buildContent(navHeight),
          ),
        ),
      ],
    );
  }

  Widget _buildContent(double navHeight) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator(color: _orange));
    }
    if (_errorMessage != null) {
      return _EstadoErro(mensagem: _errorMessage!, onRetry: _loadAgendamentos);
    }
    if (_agendamentos.isEmpty) {
      return const _EstadoVazio(
        icon: Icons.calendar_today_outlined,
        titulo: 'Nenhum turno agendado ainda',
        subtitulo:
            'Escolha uma vaga no mapa ou na aba Vagas para começar a trabalhar.',
      );
    }

    final grupos = _AgendaAgrupada(_agendamentos);
    return ListView(
      padding: EdgeInsets.fromLTRB(16, 16, 16, navHeight + 16),
      children: [
        _ResumoGanhos(
          aReceber: grupos.valorProximos,
          concluido: grupos.valorConcluidos,
          turnosProximos: grupos.proximos.length,
        ),
        const SizedBox(height: 20),
        if (grupos.proximos.isNotEmpty) ...[
          const _SectionLabel('PRÓXIMOS TURNOS'),
          const SizedBox(height: 8),
          ...grupos.proximos.map(
            (a) => _AgendamentoCard(
              agendamento: a,
              onTap: () => _showAgendamentoSheet(context, a),
            ),
          ),
        ],
        if (grupos.historico.isNotEmpty) ...[
          const SizedBox(height: 12),
          const _SectionLabel('HISTÓRICO'),
          const SizedBox(height: 8),
          ...grupos.historico.map(
            (a) => _AgendamentoCard(
              agendamento: a,
              onTap: () => _showAgendamentoSheet(context, a),
            ),
          ),
        ],
      ],
    );
  }
}

/// Separa agendamentos em próximos (ordem cronológica) e histórico (mais
/// recente primeiro) e soma os valores.
class _AgendaAgrupada {
  late final List<AgendamentoEntity> proximos;
  late final List<AgendamentoEntity> historico;

  _AgendaAgrupada(List<AgendamentoEntity> todos) {
    int porInicio(AgendamentoEntity a, AgendamentoEntity b) {
      final ia = a.vaga?.inicio ?? DateTime(2000);
      final ib = b.vaga?.inicio ?? DateTime(2000);
      return ia.compareTo(ib);
    }

    proximos = todos.where((a) => a.isProximo).toList()..sort(porInicio);
    historico = todos.where((a) => !a.isProximo).toList()
      ..sort((a, b) => porInicio(b, a));
  }

  double get valorProximos =>
      proximos.fold(0, (s, a) => s + (a.vaga?.valor ?? 0));

  /// Turnos realizados: CONCLUIDO explícito ou, enquanto o backend não tem
  /// esse status, CONFIRMADO cujo horário já passou.
  double get valorConcluidos => historico
      .where(
        (a) =>
            a.statusNormalizado == AgendamentoStatus.concluido ||
            (a.statusNormalizado == AgendamentoStatus.confirmado &&
                (a.vaga?.jaTerminou ?? false)),
      )
      .fold(0, (s, a) => s + (a.vaga?.valor ?? 0));
}

class _ResumoGanhos extends StatelessWidget {
  const _ResumoGanhos({
    required this.aReceber,
    required this.concluido,
    required this.turnosProximos,
  });

  final double aReceber;
  final double concluido;
  final int turnosProximos;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _StatCard(
            icon: Icons.event_available,
            cor: _orange,
            titulo: 'A receber',
            valor: Fmt.moeda(aReceber),
            detalhe: turnosProximos == 1 ? '1 turno' : '$turnosProximos turnos',
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _StatCard(
            icon: Icons.check_circle_outline,
            cor: _green,
            titulo: 'Realizados',
            valor: Fmt.moeda(concluido),
            detalhe: 'turnos já feitos',
          ),
        ),
      ],
    );
  }
}

// ─── Card de agendamento ──────────────────────────────────────────────────────

class _AgendamentoCard extends StatelessWidget {
  const _AgendamentoCard({
    required this.agendamento,
    required this.onTap,
    this.mostrarEntregador = false,
  });

  final AgendamentoEntity agendamento;
  final VoidCallback onTap;

  /// Visão do restaurante: mostra o entregador no lugar do restaurante.
  final bool mostrarEntregador;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final cardColor = isDark ? const Color(0xFF1E2540) : Colors.white;
    final borderColor = isDark
        ? const Color(0xFF2A3050)
        : const Color(0xFFE8EDF8);
    final textPrimary = isDark ? Colors.white : const Color(0xFF0A0E1A);

    final vaga = agendamento.vaga;
    final nomeTopo = mostrarEntregador
        ? (agendamento.motoboy?.nome ?? 'Entregador confirmado')
        : (vaga?.restaurante?.nome ?? 'Restaurante');
    final descricao = vaga?.descricao ?? 'Vaga';

    return GestureDetector(
      onTap: onTap,
      child: Opacity(
        opacity: agendamento.isProximo ? 1 : 0.7,
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: borderColor),
            boxShadow: isDark
                ? null
                : [
                    BoxShadow(
                      color: _navy.withValues(alpha: 0.06),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  mostrarEntregador
                      ? const _IconAvatar(icon: Icons.two_wheeler)
                      : _RestaurantAvatar(
                          name: nomeTopo,
                          size: 44,
                          borderRadius: 12,
                        ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          descricao,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                            color: textPrimary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          nomeTopo,
                          style: const TextStyle(
                            fontSize: 12,
                            color: _textSecondary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  _AgendamentoStatusChip(agendamento: agendamento),
                ],
              ),
              const SizedBox(height: 12),
              Divider(color: borderColor, height: 1),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Icon(
                    Icons.calendar_today_outlined,
                    size: 14,
                    color: _textSecondary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    vaga != null ? Fmt.dataRelativa(vaga.data) : '—',
                    style: const TextStyle(fontSize: 12, color: _textSecondary),
                  ),
                  const SizedBox(width: 16),
                  const Icon(
                    Icons.schedule_outlined,
                    size: 14,
                    color: _textSecondary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    vaga != null
                        ? Fmt.intervalo(vaga.horaInicio, vaga.horaFim)
                        : '—',
                    style: const TextStyle(fontSize: 12, color: _textSecondary),
                  ),
                  const Spacer(),
                  Text(
                    vaga != null ? Fmt.moeda(vaga.valor) : '—',
                    style: const TextStyle(
                      color: _orange,
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Status do agendamento ────────────────────────────────────────────────────

class _AgendamentoStatusChip extends StatelessWidget {
  const _AgendamentoStatusChip({required this.agendamento});

  final AgendamentoEntity agendamento;

  ({String label, Color color}) get _info {
    final s = agendamento.statusNormalizado;
    final vaga = agendamento.vaga;
    switch (s) {
      case AgendamentoStatus.pendente:
        return (label: 'Pendente', color: const Color(0xFFF5A623));
      case AgendamentoStatus.confirmado:
        if (vaga != null && vaga.jaTerminou) {
          return (label: 'Realizado', color: _textSecondary);
        }
        if (vaga != null && vaga.jaComecou) {
          return (label: 'Em andamento', color: _orange);
        }
        return (label: 'Confirmado', color: _green);
      case AgendamentoStatus.concluido:
        return (label: 'Concluído', color: _textSecondary);
      case AgendamentoStatus.cancelado:
        return (label: 'Cancelado', color: Colors.red.shade400);
      default:
        return (
          label: s.isEmpty ? 'Sem status' : agendamento.status,
          color: _textSecondary,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final info = _info;
    return _Pill(label: info.label, color: info.color);
  }
}

// (Perfil/Settings: ver home/perfil_tab.dart)

// ─── Widgets compartilhados ───────────────────────────────────────────────────

class _MapFab extends StatelessWidget {
  final String heroTag;
  final VoidCallback? onPressed;
  final Widget child;

  const _MapFab({
    required this.heroTag,
    required this.onPressed,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: const CircleBorder(),
      elevation: 4,
      shadowColor: Colors.black26,
      child: InkWell(
        onTap: onPressed,
        customBorder: const CircleBorder(),
        child: Container(
          width: 40,
          height: 40,
          alignment: Alignment.center,
          child: IconTheme(
            data: const IconThemeData(color: _navy, size: 20),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Provedor de tiles do mapa do entregador. CARTO não serve mais apps sem
/// chave (marca d'água "API KEY REQUIRED"), por isso o padrão é o Esri.
class _MapaEstilo {
  _MapaEstilo._();

  static const _mapTilerKey = String.fromEnvironment('MAPTILER_KEY');

  /// Limites de zoom do mapa do entregador (12 ≈ cidade, 18 ≈ rua de perto).
  static const double zoomMinimo = 12;
  static const double zoomMaximo = 18;

  /// Cor de fundo igual ao "chão" dos tiles (Esri Light/Dark Gray Canvas).
  static Color fundo(bool isDark) =>
      isDark ? const Color(0xFF363636) : const Color(0xFFE8E8E8);

  static List<String> camadas(bool isDark) {
    if (_mapTilerKey.isNotEmpty) {
      final estilo = isDark ? 'dataviz-dark' : 'dataviz';
      return [
        'https://api.maptiler.com/maps/$estilo/{z}/{x}/{y}.png?key=$_mapTilerKey',
      ];
    }
    final tom = isDark ? 'Dark' : 'Light';
    const base = 'https://server.arcgisonline.com/ArcGIS/rest/services/Canvas';
    return [
      '$base/World_${tom}_Gray_Base/MapServer/tile/{z}/{y}/{x}',
      '$base/World_${tom}_Gray_Reference/MapServer/tile/{z}/{y}/{x}',
    ];
  }

  static String get creditos => _mapTilerKey.isNotEmpty
      ? '© MapTiler · © OpenStreetMap'
      : '© Esri · HERE · Garmin · © OpenStreetMap';
}

/// Vagas de um mesmo restaurante (mesmo ponto no mapa). Um restaurante
/// costuma publicar vários turnos; empilhar um pin por vaga escondia tudo.
class _PontoRestaurante {
  _PontoRestaurante(this.posicao, this.vagas);

  final LatLng posicao;
  final List<VagaEntity> vagas;

  String get nome => vagas.first.restaurante?.nome ?? 'Restaurante';

  List<VagaEntity> get livres => vagas.where((v) => v.podeAgendar).toList();

  bool get temLivre => vagas.any((v) => v.podeAgendar);

  /// Maior valor entre as vagas que ainda dá pra pegar (ou entre todas).
  double get maiorValor {
    final base = temLivre ? livres : vagas;
    return base.map((v) => v.valor).reduce((a, b) => a > b ? a : b);
  }

  static List<_PontoRestaurante> agrupar(List<VagaEntity> vagas) {
    final grupos = <String, List<VagaEntity>>{};
    for (final v in vagas.where((v) => v.temLocalizacao)) {
      final chave =
          '${v.restaurante?.id ?? ''}|'
          '${v.latitude!.toStringAsFixed(5)},${v.longitude!.toStringAsFixed(5)}';
      grupos.putIfAbsent(chave, () => []).add(v);
    }
    return grupos.values
        .map(
          (l) => _PontoRestaurante(
            LatLng(l.first.latitude!, l.first.longitude!),
            l..sort((a, b) => a.inicio.compareTo(b.inicio)),
          ),
        )
        .toList();
  }
}

/// Pin do mapa: restaurantezinho (loja) com o valor do turno em cima e o
/// número de turnos no selo. Fica cinza com cadeado quando todas as vagas
/// dele batem com um turno que o entregador já pegou.
class _RestaurantePin extends StatelessWidget {
  const _RestaurantePin({required this.ponto, required this.onTap});

  final _PontoRestaurante ponto;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final livre = ponto.temLivre;
    final cor = livre ? _orange : const Color(0xFF9AA3B8);
    final qtd = ponto.vagas.length;

    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Valor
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
              '${qtd > 1 ? 'até ' : ''}${Fmt.moedaCurta(ponto.maiorValor)}',
              style: TextStyle(
                color: livre ? _navy : _textSecondary,
                fontSize: 10.5,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.2,
              ),
            ),
          ),
          const SizedBox(height: 3),
          // Restaurantezinho
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 38,
                height: 38,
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
                child: Icon(
                  livre ? Icons.storefront_rounded : Icons.lock_clock,
                  color: Colors.white,
                  size: 19,
                ),
              ),
              if (qtd > 1)
                Positioned(
                  top: -4,
                  right: -6,
                  child: Container(
                    constraints: const BoxConstraints(minWidth: 18),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      color: _navy,
                      borderRadius: BorderRadius.circular(9),
                      border: Border.all(color: Colors.white, width: 1.5),
                    ),
                    child: Text(
                      '$qtd',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          CustomPaint(painter: _TrianglePainter(cor), size: const Size(10, 6)),
        ],
      ),
    );
  }
}

/// Botão "Ir": abre Waze ou Google Maps com a rota até o restaurante.
/// Usa o ponto da vaga; se não tiver, o do restaurante; por último o endereço.
class _IrButton extends StatelessWidget {
  const _IrButton({required this.vaga, this.expandido = false});

  final VagaEntity vaga;

  /// true: botão largo "Ir até o restaurante" (ficha do turno agendado).
  final bool expandido;

  DestinoRota get _destino {
    if (vaga.temLocalizacao) {
      return DestinoRota(latitude: vaga.latitude, longitude: vaga.longitude);
    }
    final r = vaga.restaurante;
    if (r == null) return const DestinoRota();
    final cidade = [
      r.cidade,
      r.estado,
    ].where((p) => p != null && p.trim().isNotEmpty).join(' - ');
    return DestinoRota(
      latitude: r.latitude,
      longitude: r.longitude,
      endereco: [
        r.endereco,
        r.numero,
        r.bairro,
        cidade,
      ].where((p) => p != null && p.trim().isNotEmpty).join(', '),
    );
  }

  @override
  Widget build(BuildContext context) {
    final botao = FilledButton.icon(
      onPressed: () => abrirRota(context, _destino),
      icon: Icon(Icons.directions, size: expandido ? 22 : 18),
      label: Text(expandido ? 'Ir até o restaurante' : 'Ir'),
      style: FilledButton.styleFrom(
        backgroundColor: _navy,
        foregroundColor: Colors.white,
        visualDensity: expandido ? null : VisualDensity.compact,
        padding: expandido
            ? const EdgeInsets.symmetric(vertical: 14)
            : const EdgeInsets.symmetric(horizontal: 14),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(expandido ? 14 : 12),
        ),
        textStyle: TextStyle(
          fontWeight: FontWeight.w700,
          fontSize: expandido ? 16 : null,
        ),
      ),
    );
    return expandido ? SizedBox(width: double.infinity, child: botao) : botao;
  }
}

/// Lista os turnos de um restaurante quando o pin tem mais de uma vaga.
class _PontoRestauranteSheet extends StatelessWidget {
  const _PontoRestauranteSheet({
    required this.ponto,
    required this.onTapVaga,
    this.distanciaMetros,
    this.onVerTodas,
  });

  final _PontoRestaurante ponto;
  final double? distanciaMetros;
  final ValueChanged<VagaEntity> onTapVaga;

  /// Atalho pra aba Vagas (lista completa com filtros).
  final VoidCallback? onVerTodas;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF1E2540) : Colors.white;
    final textPrimary = isDark ? Colors.white : const Color(0xFF0A0E1A);
    final livres = ponto.livres.length;
    // Livres primeiro (em ordem de horário), bloqueadas no fim.
    final turnos = [...ponto.vagas]
      ..sort((a, b) {
        final l = (b.podeAgendar ? 1 : 0).compareTo(a.podeAgendar ? 1 : 0);
        return l != 0 ? l : a.inicio.compareTo(b.inicio);
      });
    final divisor = isDark ? const Color(0xFF2A3050) : const Color(0xFFE8EDF8);

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.75,
      ),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.fromLTRB(
        20,
        12,
        20,
        12 + MediaQuery.of(context).padding.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SheetHandle(),
          const SizedBox(height: 16),
          Row(
            children: [
              _RestaurantAvatar(
                name: ponto.nome,
                fotoUrl: ponto.vagas.first.restaurante?.fotoUrl,
                size: 48,
                borderRadius: 14,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ponto.nome,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                        color: textPrimary,
                      ),
                    ),
                    Text(
                      [
                        livres == 1 ? '1 turno livre' : '$livres turnos livres',
                        if (distanciaMetros != null)
                          'a ${Fmt.distancia(distanciaMetros!)}',
                      ].join(' · '),
                      style: const TextStyle(
                        color: _textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              _IrButton(vaga: ponto.vagas.first),
            ],
          ),
          const SizedBox(height: 12),
          Divider(height: 1, color: divisor),
          Flexible(
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: turnos.length,
              separatorBuilder: (_, _) => Divider(height: 1, color: divisor),
              itemBuilder: (_, i) {
                final v = turnos[i];
                return _TurnoLinha(vaga: v, onTap: () => onTapVaga(v));
              },
            ),
          ),
          Divider(height: 1, color: divisor),
          const SizedBox(height: 4),
          if (onVerTodas != null)
            Center(
              child: TextButton.icon(
                onPressed: onVerTodas,
                icon: const Icon(Icons.list_alt, size: 18),
                label: const Text('Ver todas as vagas'),
              ),
            ),
        ],
      ),
    );
  }
}

/// Linha compacta de turno na ficha do restaurante (o nome do restaurante
/// já está no cabeçalho, então aqui só vai o que muda entre os turnos).
///
///   Almoço · Amanhã                 R$ 80   ›
///   🕒 11:00 – 15:00                R$ 20/h
class _TurnoLinha extends StatelessWidget {
  const _TurnoLinha({required this.vaga, required this.onTap});

  final VagaEntity vaga;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary = isDark ? Colors.white : const Color(0xFF0A0E1A);
    final porHora = _VagaCard.valorHora(vaga);
    final bloqueada = !vaga.podeAgendar;
    const secundario = TextStyle(fontSize: 13, color: _textSecondary);

    return Opacity(
      opacity: bloqueada ? 0.5 : 1,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${_VagaCard.rotuloTurno(vaga)} · '
                      '${Fmt.dataRelativa(vaga.data)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: textPrimary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Icon(
                          bloqueada
                              ? Icons.lock_clock
                              : Icons.schedule_outlined,
                          size: 14,
                          color: _textSecondary,
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            bloqueada && vaga.conflitoHorario
                                ? '${Fmt.intervalo(vaga.horaInicio, vaga.horaFim)}'
                                      ' · choque com seu turno'
                                : Fmt.intervalo(vaga.horaInicio, vaga.horaFim),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: secundario,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    Fmt.moedaCurta(vaga.valor),
                    style: TextStyle(
                      color: bloqueada ? _textSecondary : _orange,
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
                  ),
                  if (porHora != null)
                    Text(
                      porHora,
                      style: const TextStyle(
                        fontSize: 12,
                        color: _textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 4),
              const Icon(Icons.chevron_right, color: _textSecondary, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}

class _TrianglePainter extends CustomPainter {
  const _TrianglePainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = ui.Paint()..color = color;
    final path = ui.Path()
      ..moveTo(0, 0)
      ..lineTo(size.width / 2, size.height)
      ..lineTo(size.width, 0)
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_TrianglePainter old) => old.color != color;
}

/// Card de vaga (aba Vagas, lista do restaurante no mapa).
///
///   [foto] Pizzaria Guaianases          R$ 80
///          Almoço · Amanhã             R$ 20/h
///          🕒 11:00 – 15:00 · 📍 2,4 km
class _VagaCard extends StatelessWidget {
  const _VagaCard({
    required this.vaga,
    required this.onTap,
    this.distanciaMetros,
    this.mostrarData = true,
  });

  final VagaEntity vaga;
  final VoidCallback onTap;
  final double? distanciaMetros;

  /// false quando a lista já tem o cabeçalho do dia.
  final bool mostrarData;

  /// Nome do turno sem repetir o restaurante:
  /// "Entregas almoço - Pizzaria Guaianases" → "Almoço".
  static String rotuloTurno(VagaEntity v) {
    var t = v.descricao.trim();
    final nome = v.restaurante?.nome.trim() ?? '';
    if (nome.isNotEmpty) {
      t = t.replaceAll(RegExp(RegExp.escape(nome), caseSensitive: false), '');
    }
    t = t
        .replaceAll(RegExp(r'^[\s\-–—·|:,]+|[\s\-–—·|:,]+$'), '')
        .replaceFirst(RegExp(r'^entregas?\s+', caseSensitive: false), '');
    // Descrição vazia ou só com horário ("16:00–20:00"): usa o período.
    if (t.isEmpty || RegExp(r'^[\d\s:hH\-–—às]+$').hasMatch(t)) {
      return periodo(v);
    }
    return t[0].toUpperCase() + t.substring(1);
  }

  /// Período do dia pelo horário de início.
  static String periodo(VagaEntity v) {
    final h = v.inicio.hour;
    if (h < 5) return 'Madrugada';
    if (h < 12) return 'Manhã';
    if (h < 18) return 'Tarde';
    return 'Noite';
  }

  /// "R$ 20/h" (ou "R$ 27,50/h" quando não é redondo).
  static String? valorHora(VagaEntity v) {
    final horas = v.duracaoHoras;
    if (horas <= 0) return null;
    final porHora = v.valor / horas;
    final txt = porHora % 1 == 0 ? Fmt.moedaCurta(porHora) : Fmt.moeda(porHora);
    return '$txt/h';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark ? const Color(0xFF1E2540) : Colors.white;
    final borderColor = isDark
        ? const Color(0xFF2A3050)
        : const Color(0xFFE8EDF8);
    final textPrimary = isDark ? Colors.white : const Color(0xFF0A0E1A);
    final restaurante = vaga.restaurante;
    final porHora = valorHora(vaga);

    const secundario = TextStyle(fontSize: 13, color: _textSecondary);
    const iconeMeta = 14.0;

    return Opacity(
      opacity: vaga.conflitoHorario ? 0.55 : 1,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: borderColor),
          boxShadow: isDark
              ? null
              : [
                  BoxShadow(
                    color: _navy.withValues(alpha: 0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _RestaurantAvatar(
                        name: restaurante?.nome ?? '?',
                        fotoUrl: restaurante?.fotoUrl,
                        size: 52,
                        borderRadius: 14,
                      ),
                      const SizedBox(width: 12),

                      // Restaurante · turno · horário e distância
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              restaurante?.nome ?? vaga.descricao,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                                color: textPrimary,
                                letterSpacing: -0.2,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              mostrarData
                                  ? '${rotuloTurno(vaga)} · '
                                        '${Fmt.dataRelativa(vaga.data)}'
                                  : rotuloTurno(vaga),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: secundario.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                const Icon(
                                  Icons.schedule_outlined,
                                  size: iconeMeta,
                                  color: _textSecondary,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  Fmt.intervalo(vaga.horaInicio, vaga.horaFim),
                                  style: secundario,
                                ),
                                if (distanciaMetros != null) ...[
                                  const SizedBox(width: 12),
                                  const Icon(
                                    Icons.place_outlined,
                                    size: iconeMeta,
                                    color: _textSecondary,
                                  ),
                                  const SizedBox(width: 2),
                                  Flexible(
                                    child: Text(
                                      Fmt.distancia(distanciaMetros!),
                                      style: secundario,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),

                      // Valor do turno + valor por hora
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            Fmt.moedaCurta(vaga.valor),
                            style: const TextStyle(
                              color: _orange,
                              fontWeight: FontWeight.w800,
                              fontSize: 18,
                              letterSpacing: -0.3,
                            ),
                          ),
                          if (porHora != null)
                            Text(
                              porHora,
                              style: const TextStyle(
                                fontSize: 12,
                                color: _textSecondary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                  if (vaga.conflitoHorario) ...[
                    const SizedBox(height: 10),
                    const Row(
                      children: [
                        Icon(Icons.lock_clock, size: 14, color: _textSecondary),
                        SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Indisponível: você já tem um turno nesse horário',
                            style: TextStyle(
                              fontSize: 12,
                              color: _textSecondary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RestaurantAvatar extends StatelessWidget {
  final String name;
  final double size;
  final double borderRadius;

  /// Foto do restaurante. Sem foto (ou se falhar ao carregar), mostra a
  /// inicial do nome.
  final String? fotoUrl;

  const _RestaurantAvatar({
    required this.name,
    this.size = 40,
    this.borderRadius = 50,
    this.fotoUrl,
  });

  @override
  Widget build(BuildContext context) {
    final url = fotoUrl;
    if (url != null &&
        (url.startsWith('http://') || url.startsWith('https://'))) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: CachedNetworkImage(
          imageUrl: url,
          width: size,
          height: size,
          fit: BoxFit.cover,
          placeholder: (_, _) => _inicial(),
          errorWidget: (_, _, _) => _inicial(),
        ),
      );
    }
    return _inicial();
  }

  Widget _inicial() {
    final letter = name.isNotEmpty ? name[0].toUpperCase() : '?';
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: _orange.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(borderRadius),
      ),
      alignment: Alignment.center,
      child: Text(
        letter,
        style: TextStyle(
          color: _orange,
          fontWeight: FontWeight.w700,
          fontSize: size * 0.4,
        ),
      ),
    );
  }
}

class _IconAvatar extends StatelessWidget {
  const _IconAvatar({required this.icon});
  final IconData icon;
  static const double size = 44;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: _green.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      alignment: Alignment.center,
      child: Icon(icon, color: _green, size: size * 0.5),
    );
  }
}

/// Etiqueta colorida arredondada (status).
class _Pill extends StatelessWidget {
  const _Pill({required this.label, required this.color});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

/// Alça no topo dos bottom sheets.
class _SheetHandle extends StatelessWidget {
  const _SheetHandle();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 36,
        height: 4,
        decoration: BoxDecoration(
          color: const Color(0xFFCBD3E8),
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    );
  }
}

/// Cabeçalho azul das abas em lista. Atualizar é puxando a lista pra baixo
/// (e automático quando algo muda) — sem botão ⟳ duplicado aqui.
class _TabHeader extends StatelessWidget {
  const _TabHeader({required this.titulo, this.subtitulo});

  final String titulo;
  final String? subtitulo;

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      // Cabeçalho azul-marinho: hora/bateria em branco.
      value: SystemBars.sobreEscuro,
      child: Container(
        width: double.infinity,
        color: _navy,
        padding: EdgeInsets.fromLTRB(20, topPadding + 16, 20, 20),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    titulo,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                    ),
                  ),
                  if (subtitulo != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitulo!,
                      style: const TextStyle(
                        color: Colors.white60,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Linha horizontal de chips de filtro.
class _FiltroChips<T> extends StatelessWidget {
  const _FiltroChips({
    required this.valor,
    required this.opcoes,
    required this.onChanged,
  });

  final T valor;
  final Map<T, String> opcoes;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
        children: opcoes.entries.map((e) {
          final ativo = e.key == valor;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(e.value),
              selected: ativo,
              onSelected: (_) => onChanged(e.key),
              selectedColor: _orange,
              labelStyle: TextStyle(
                color: ativo ? Colors.white : null,
                fontWeight: FontWeight.w600,
                fontSize: 12,
              ),
              showCheckmark: false,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

/// Estado de erro com "Tentar novamente" (rolável pra funcionar com
/// RefreshIndicator).
class _EstadoErro extends StatelessWidget {
  const _EstadoErro({required this.mensagem, required this.onRetry});
  final String mensagem;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(32),
      children: [
        const SizedBox(height: 40),
        Center(
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.red.withValues(alpha: 0.08),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.cloud_off_outlined,
              color: Colors.red.shade400,
              size: 36,
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          mensagem,
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.red.shade400, fontSize: 14),
        ),
        const SizedBox(height: 20),
        Center(
          child: ElevatedButton(
            onPressed: onRetry,
            child: const Text('Tentar novamente'),
          ),
        ),
      ],
    );
  }
}

/// Estado vazio (rolável pra funcionar com RefreshIndicator).
class _EstadoVazio extends StatelessWidget {
  const _EstadoVazio({
    required this.icon,
    required this.titulo,
    this.subtitulo,
  });
  final IconData icon;
  final String titulo;
  final String? subtitulo;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ListView(
      padding: const EdgeInsets.all(32),
      children: [
        const SizedBox(height: 40),
        Center(
          child: Container(
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: _orange.withValues(alpha: 0.08),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 52, color: _orange),
          ),
        ),
        const SizedBox(height: 20),
        Text(
          titulo,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: isDark ? Colors.white : _navy,
          ),
        ),
        if (subtitulo != null) ...[
          const SizedBox(height: 8),
          Text(
            subtitulo!,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 14, color: _textSecondary),
          ),
        ],
      ],
    );
  }
}

/// Bloco de destaque do valor do turno.
class _ValorDestaque extends StatelessWidget {
  const _ValorDestaque({
    required this.label,
    required this.valor,
    required this.isDark,
    required this.textPrimary,
    this.detalhe,
  });

  final String label;
  final double valor;
  final bool isDark;
  final Color textPrimary;
  final String? detalhe;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF252B3E) : const Color(0xFFF5F7FF),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: _orange.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.payments_outlined,
              color: _orange,
              size: 22,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(fontSize: 12, color: _textSecondary),
                ),
                Text(
                  Fmt.moeda(valor),
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    color: textPrimary,
                    letterSpacing: -0.5,
                  ),
                ),
              ],
            ),
          ),
          if (detalhe != null)
            Text(
              detalhe!,
              style: const TextStyle(fontSize: 12, color: _textSecondary),
            ),
        ],
      ),
    );
  }
}

/// Caixa de aviso informativa (ação indisponível, etc.).
class _AvisoBox extends StatelessWidget {
  const _AvisoBox({required this.icon, required this.texto, this.cor});
  final IconData icon;
  final String texto;
  final Color? cor;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final c = cor ?? (isDark ? Colors.white70 : _navy);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: c),
          const SizedBox(width: 10),
          Expanded(
            child: Text(texto, style: TextStyle(fontSize: 12.5, color: c)),
          ),
        ],
      ),
    );
  }
}

/// Card de número-resumo (painel do restaurante, ganhos do entregador).
class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.cor,
    required this.titulo,
    required this.valor,
    this.detalhe,
    this.onTap,
  });

  final IconData icon;
  final Color cor;
  final String titulo;
  final String valor;
  final String? detalhe;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E2540) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isDark ? const Color(0xFF2A3050) : const Color(0xFFE8EDF8),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 16, color: cor),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    titulo,
                    style: const TextStyle(fontSize: 12, color: _textSecondary),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              valor,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: isDark ? Colors.white : const Color(0xFF0A0E1A),
                letterSpacing: -0.4,
              ),
            ),
            if (detalhe != null)
              Text(
                detalhe!,
                style: const TextStyle(fontSize: 11, color: _textSecondary),
              ),
          ],
        ),
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final bool isDark;

  const _InfoTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF252B3E) : const Color(0xFFF5F7FF),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, size: 15, color: _textSecondary),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(fontSize: 10, color: _textSecondary),
                ),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        color: _textSecondary,
        fontSize: 12,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.5,
      ),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  final Widget child;
  const _SettingsCard({required this.child});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E2540) : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? const Color(0xFF2A3050) : const Color(0xFFE8EDF8),
        ),
      ),
      child: child,
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final Color? iconColor;
  final String title;
  final Color? titleColor;
  final VoidCallback? onTap;

  const _SettingsTile({
    required this.icon,
    required this.title,
    this.iconColor,
    this.titleColor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: Icon(
        icon,
        color:
            iconColor ??
            (Theme.of(context).brightness == Brightness.dark
                ? Colors.white70
                : _navy),
        size: 22,
      ),
      title: Text(
        title,
        style: TextStyle(
          color: titleColor,
          fontWeight: FontWeight.w500,
          fontSize: 15,
        ),
      ),
      trailing: onTap != null
          ? const Icon(Icons.chevron_right, size: 18, color: _textSecondary)
          : null,
    );
  }
}
