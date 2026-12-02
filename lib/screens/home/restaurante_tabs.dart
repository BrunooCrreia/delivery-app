part of '../home_screen.dart';

// ─── Banner: cadastro em análise ─────────────────────────────────────────────

class _AprovacaoBanner extends StatelessWidget {
  const _AprovacaoBanner();

  @override
  Widget build(BuildContext context) {
    return const _AvisoBox(
      icon: Icons.hourglass_top_outlined,
      cor: AppColors.gold,
      texto:
          'Seu cadastro está em análise. Assim que for aprovado você poderá '
          'publicar vagas para os entregadores.',
    );
  }
}

// ─── Início (painel do restaurante) ──────────────────────────────────────────

class _RestauranteInicioTab extends StatefulWidget {
  const _RestauranteInicioTab({
    required this.onVerVagas,
    required this.onVerEscala,
  });

  final VoidCallback onVerVagas;
  final VoidCallback onVerEscala;

  @override
  State<_RestauranteInicioTab> createState() => _RestauranteInicioTabState();
}

class _RestauranteInicioTabState extends State<_RestauranteInicioTab> {
  final VagasService _vagasService = VagasService();
  List<VagaEntity> _vagas = [];
  String? _nome;
  bool? _aprovado;
  bool _isLoading = true;
  String? _erro;

  @override
  void initState() {
    super.initState();
    _load();
    AppEvents.dadosAlterados.addListener(_load);
  }

  @override
  void dispose() {
    AppEvents.dadosAlterados.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _erro = null;
    });
    final storage = AuthStorage();
    _nome = await storage.getUserName();
    _aprovado = await storage.getRestauranteAprovado();
    try {
      final vagas = await _vagasService.getMinhasVagas();
      if (!mounted) return;
      setState(() {
        _vagas = vagas..sort((a, b) => a.inicio.compareTo(b.inicio));
        _isLoading = false;
      });
    } on TokenException catch (e) {
      if (mounted) await _sessaoExpirada(context, e.message);
    } on HttpException catch (e) {
      if (!mounted) return;
      setState(() {
        _erro = e.message;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _erro = 'Não foi possível carregar o painel.';
        _isLoading = false;
      });
    }
  }

  void _abrirVaga(VagaEntity v) {
    showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) =>
          _MinhaVagaDetailSheet(vaga: v, vagasService: _vagasService),
    );
  }

  @override
  Widget build(BuildContext context) {
    final navHeight = 64 + 12 + MediaQuery.of(context).padding.bottom;
    final primeiroNome = (_nome ?? '').trim().split(' ').first;

    return Column(
      children: [
        _TabHeader(
          titulo: primeiroNome.isEmpty ? 'Olá!' : 'Olá, $primeiroNome',
          subtitulo: 'Painel do restaurante',
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _load,
            color: AppColors.blue,
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: AppColors.blue),
                  )
                : _erro != null
                ? _EstadoErro(mensagem: _erro!, onRetry: _load)
                : _buildPainel(navHeight),
          ),
        ),
      ],
    );
  }

  Widget _buildPainel(double navHeight) {
    final agora = DateTime.now();
    final futuras = _vagas.where((v) => !v.jaTerminou).toList();
    final abertas = futuras.where((v) => v.isAberta && !v.jaComecou).toList();
    final preenchidas = futuras
        .where((v) => v.statusNormalizado == VagaStatus.confirmada)
        .toList();
    final hoje = futuras
        .where(
          (v) =>
              v.data.year == agora.year &&
              v.data.month == agora.month &&
              v.data.day == agora.day,
        )
        .toList();
    final semana = agora.add(const Duration(days: 7));
    final custoSemana = preenchidas
        .where((v) => v.inicio.isBefore(semana))
        .fold<double>(0, (s, v) => s + v.valor);

    // Vagas que começam nas próximas 24h e ainda não têm ninguém.
    final urgentes = abertas
        .where((v) => v.inicio.difference(agora).inHours < 24)
        .toList();

    return ListView(
      padding: EdgeInsets.fromLTRB(16, 16, 16, navHeight + 16),
      children: [
        if (_aprovado == false) ...[
          const _AprovacaoBanner(),
          const SizedBox(height: 16),
        ],

        Row(
          children: [
            Expanded(
              child: _StatCard(
                icon: Icons.campaign_outlined,
                cor: AppColors.blue,
                titulo: 'Vagas abertas',
                valor: '${abertas.length}',
                detalhe: 'aguardando entregador',
                onTap: widget.onVerVagas,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _StatCard(
                icon: Icons.groups_outlined,
                cor: AppColors.green,
                titulo: 'Preenchidas',
                valor: '${preenchidas.length}',
                detalhe: 'com entregador',
                onTap: widget.onVerEscala,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _StatCard(
                icon: Icons.today_outlined,
                cor: AppColors.cyan,
                titulo: 'Turnos hoje',
                valor: '${hoje.length}',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _StatCard(
                icon: Icons.payments_outlined,
                cor: AppColors.cyan,
                titulo: 'Custo (7 dias)',
                valor: Fmt.moeda(custoSemana),
                detalhe: 'turnos preenchidos',
              ),
            ),
          ],
        ),

        if (urgentes.isNotEmpty) ...[
          const SizedBox(height: 20),
          _AvisoBox(
            icon: Icons.warning_amber_rounded,
            cor: AppColors.gold,
            texto: urgentes.length == 1
                ? '1 vaga começa nas próximas 24h e ainda não tem entregador. '
                      'Considere aumentar o valor.'
                : '${urgentes.length} vagas começam nas próximas 24h e ainda '
                      'não têm entregador. Considere aumentar o valor.',
          ),
        ],

        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: _aprovado == false
                ? null
                : () => _abrirFormVaga(context),
            icon: const Icon(Icons.add),
            label: const Text('Publicar nova vaga'),
          ),
        ),

        const SizedBox(height: 24),
        Row(
          children: [
            const Expanded(child: _SectionLabel('PRÓXIMOS TURNOS')),
            if (futuras.isNotEmpty)
              TextButton(
                onPressed: widget.onVerVagas,
                child: const Text('Ver todas'),
              ),
          ],
        ),
        const SizedBox(height: 4),
        if (futuras.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Text(
              'Nenhum turno programado. Publique uma vaga para encontrar '
              'entregadores.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.muted),
            ),
          )
        else
          ...futuras
              .take(5)
              .map((v) => _MinhaVagaCard(vaga: v, onTap: () => _abrirVaga(v))),
      ],
    );
  }
}

// ─── Escala (quem vem trabalhar) ─────────────────────────────────────────────

class _EscalaTab extends StatefulWidget {
  const _EscalaTab();

  @override
  State<_EscalaTab> createState() => _EscalaTabState();
}

class _EscalaTabState extends State<_EscalaTab> {
  final VagasService _vagasService = VagasService();
  final AgendamentoService _agendamentoService = AgendamentoService();

  List<AgendamentoEntity> _itens = [];
  bool _isLoading = true;
  String? _erro;

  /// true quando GET /agendamentos/restaurante ainda não existe no backend
  /// e a escala foi montada só a partir das vagas preenchidas.
  bool _semDadosEntregador = false;

  @override
  void initState() {
    super.initState();
    _load();
    AppEvents.dadosAlterados.addListener(_load);
  }

  @override
  void dispose() {
    AppEvents.dadosAlterados.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _erro = null;
    });

    try {
      List<AgendamentoEntity> itens;
      var fallback = false;
      try {
        itens = (await _agendamentoService.getAgendamentosRestaurante())
            .where((a) => a.vaga != null)
            .toList();
      } on TokenException {
        rethrow;
      } on HttpException {
        // Endpoint ainda não disponível: monta a escala a partir das vagas
        // preenchidas (sem dados do entregador e sem ações).
        fallback = true;
        final vagas = await _vagasService.getMinhasVagas();
        itens = vagas
            .where((v) => v.statusNormalizado == VagaStatus.confirmada)
            .map(
              (v) => AgendamentoEntity(
                vaga: v,
                status: AgendamentoStatus.confirmado,
              ),
            )
            .toList();
      }
      if (!mounted) return;
      setState(() {
        _itens = itens;
        _semDadosEntregador = fallback;
        _isLoading = false;
      });
    } on TokenException catch (e) {
      if (mounted) await _sessaoExpirada(context, e.message);
    } on HttpException catch (e) {
      if (!mounted) return;
      setState(() {
        _erro = e.message;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _erro = 'Não foi possível carregar a escala.';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final navHeight = 64 + 12 + MediaQuery.of(context).padding.bottom;

    return Column(
      children: [
        _TabHeader(
          titulo: 'Escala',
          subtitulo: 'Entregadores confirmados nos seus turnos',
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _load,
            color: AppColors.blue,
            child: _buildContent(navHeight),
          ),
        ),
      ],
    );
  }

  Widget _buildContent(double navHeight) {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.blue),
      );
    }
    if (_erro != null) {
      return _EstadoErro(mensagem: _erro!, onRetry: _load);
    }
    if (_itens.isEmpty) {
      return const _EstadoVazio(
        icon: Icons.groups_outlined,
        titulo: 'Nenhum entregador escalado ainda',
        subtitulo:
            'Quando um entregador pegar uma das suas vagas, ele aparece aqui.',
      );
    }

    final grupos = _AgendaAgrupada(_itens);
    return ListView(
      padding: EdgeInsets.fromLTRB(16, 16, 16, navHeight + 16),
      children: [
        if (_semDadosEntregador) ...[
          const _AvisoBox(
            icon: Icons.info_outline,
            texto:
                'Nome e contato dos entregadores aparecem aqui assim que o '
                'servidor for atualizado.',
          ),
          const SizedBox(height: 16),
        ],
        Row(
          children: [
            Expanded(
              child: _StatCard(
                icon: Icons.event_available,
                cor: AppColors.green,
                titulo: 'Próximos turnos',
                valor: '${grupos.proximos.length}',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _StatCard(
                icon: Icons.payments_outlined,
                cor: AppColors.blue,
                titulo: 'A pagar',
                valor: Fmt.moeda(grupos.valorProximos),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        if (grupos.proximos.isNotEmpty) ...[
          const _SectionLabel('PRÓXIMOS'),
          const SizedBox(height: 8),
          ...grupos.proximos.map(
            (a) => _AgendamentoCard(
              agendamento: a,
              mostrarEntregador: true,
              onTap: () =>
                  _showAgendamentoSheet(context, a, visaoRestaurante: true),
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
              mostrarEntregador: true,
              onTap: () =>
                  _showAgendamentoSheet(context, a, visaoRestaurante: true),
            ),
          ),
        ],
      ],
    );
  }
}
