part of '../home_screen.dart';

// ─── Perfil Tab ──────────────────────────────────────────────────────────────

class _PerfilTab extends StatefulWidget {
  const _PerfilTab({required this.isRestaurante});

  final bool isRestaurante;

  @override
  State<_PerfilTab> createState() => _PerfilTabState();
}

class _PerfilTabState extends State<_PerfilTab> {
  final PerfilService _perfilService = PerfilService();

  String? _nome;
  String? _email;
  String? _photoUrl;
  Map<String, dynamic>? _perfil;
  bool _carregandoPerfil = true;

  /// A barra de status é transparente: quando o cabeçalho azul sai da tela,
  /// uma faixa com a cor de fundo cobre a área da hora/bateria pra o conteúdo
  /// rolado não passar por baixo dos ícones.
  final _headerKey = GlobalKey();
  bool _cobrirStatusBar = false;

  bool _onScroll(ScrollNotification n) {
    if (n.depth != 0) return false;
    final alturaHeader = _headerKey.currentContext?.size?.height ?? 0;
    final topo = MediaQuery.paddingOf(context).top;
    final cobrir = n.metrics.pixels > alturaHeader - topo;
    if (cobrir != _cobrirStatusBar) setState(() => _cobrirStatusBar = cobrir);
    return false;
  }

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    final storage = AuthStorage();
    final nome = await storage.getUserName();
    final email = await storage.getUserEmail();
    final photo = await storage.getUserPhoto();
    if (mounted) {
      setState(() {
        _nome = nome;
        _email = email;
        _photoUrl = photo;
      });
    }
    await _loadPerfil();
  }

  Future<void> _loadPerfil() async {
    if (mounted) setState(() => _carregandoPerfil = true);
    try {
      final perfil = await _perfilService.getPerfil();
      if (!mounted) return;
      setState(() {
        _perfil = perfil;
        _nome = (perfil['nome'] as String?)?.trim().isNotEmpty == true
            ? perfil['nome'] as String
            : _nome;
        _email = perfil['email'] as String? ?? _email;
        _carregandoPerfil = false;
      });
    } on TokenException catch (e) {
      if (mounted) await _sessaoExpirada(context, e.message);
    } catch (_) {
      if (mounted) setState(() => _carregandoPerfil = false);
    }
  }

  Future<void> _handleLogout() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sair da conta'),
        content: const Text('Deseja mesmo sair?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Sair', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await AuthStorage().logout();
    if (mounted) {
      Navigator.of(
        context,
      ).pushNamedAndRemoveUntil(AppRoutes.login, (_) => false);
    }
  }

  Future<void> _editar() async {
    final atualizado = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _EditarPerfilSheet(
        perfil: _perfil ?? {'nome': _nome},
        isRestaurante: widget.isRestaurante,
        service: _perfilService,
      ),
    );
    if (atualizado == true) _loadUserData();
  }

  void _comoFunciona() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Como funciona'),
        content: Text(
          widget.isRestaurante
              ? '1. Publique uma vaga com data, horário e valor do turno.\n\n'
                    '2. Entregadores da região veem sua vaga no mapa e se '
                    'candidatam.\n\n'
                    '3. O primeiro que confirmar fica com o turno — você vê '
                    'quem é na aba Escala.\n\n'
                    '4. Depois do turno, marque como concluído.'
              : '1. Veja no mapa ou na lista as vagas abertas em '
                    'restaurantes perto de você.\n\n'
                    '2. Escolha um turno (data, horário e valor fixos) e '
                    'confirme.\n\n'
                    '3. O turno fica na sua Agenda. Se não puder ir, cancele '
                    'com antecedência.\n\n'
                    '4. Compareça no horário e faça as entregas do restaurante '
                    'durante o turno.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Entendi'),
          ),
        ],
      ),
    );
  }

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.length >= 2 && parts[0].isNotEmpty && parts[1].isNotEmpty) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return name.isNotEmpty ? name[0].toUpperCase() : '?';
  }

  String? _campo(String chave) {
    final v = _perfil?[chave];
    if (v == null) return null;
    final s = v.toString().trim();
    return s.isEmpty ? null : s;
  }

  @override
  Widget build(BuildContext context) {
    final themeNotifier = ThemeNotifierProvider.of(context);
    final topPadding = MediaQuery.of(context).padding.top;
    final navHeight = 64 + 12 + MediaQuery.of(context).padding.bottom;

    final nome = _nome ?? AppStrings.settingsSemNome;
    final isUrl =
        _photoUrl != null &&
        (_photoUrl!.startsWith('http://') || _photoUrl!.startsWith('https://'));

    return Stack(
      children: [
        NotificationListener<ScrollNotification>(
          onNotification: _onScroll,
          child: SingleChildScrollView(
            padding: EdgeInsets.only(bottom: navHeight + 16),
            child: Column(
              children: [
                // ── Header com avatar ──
                AnnotatedRegion<SystemUiOverlayStyle>(
                  value: SystemBars.sobreEscuro,
                  child: Container(
                    key: _headerKey,
                    width: double.infinity,
                    padding: EdgeInsets.fromLTRB(24, topPadding + 24, 24, 28),
                    color: _navy,
                    child: Column(
                      children: [
                        CircleAvatar(
                          radius: 44,
                          backgroundColor: _orange.withValues(alpha: 0.2),
                          backgroundImage: isUrl
                              ? NetworkImage(_photoUrl!)
                              : null,
                          child: isUrl
                              ? null
                              : widget.isRestaurante
                              ? const Icon(
                                  Icons.storefront,
                                  color: _orange,
                                  size: 38,
                                )
                              : Text(
                                  _initials(nome),
                                  style: const TextStyle(
                                    color: _orange,
                                    fontSize: 28,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          nome,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.3,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        if (_email != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            _email!,
                            style: const TextStyle(
                              color: Colors.white60,
                              fontSize: 13,
                            ),
                          ),
                        ],
                        const SizedBox(height: 8),
                        _Pill(
                          label: widget.isRestaurante
                              ? 'Restaurante'
                              : 'Entregador',
                          color: _green,
                        ),
                      ],
                    ),
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ── Meus dados ──
                      Row(
                        children: [
                          const Expanded(child: _SectionLabel('MEUS DADOS')),
                          TextButton.icon(
                            onPressed: _carregandoPerfil ? null : _editar,
                            icon: const Icon(Icons.edit_outlined, size: 16),
                            label: const Text('Editar'),
                          ),
                        ],
                      ),
                      _SettingsCard(
                        child: _carregandoPerfil
                            ? const Padding(
                                padding: EdgeInsets.all(20),
                                child: Center(
                                  child: CircularProgressIndicator(
                                    color: _orange,
                                  ),
                                ),
                              )
                            : _perfil == null
                            ? const Padding(
                                padding: EdgeInsets.all(16),
                                child: Text(
                                  'Não foi possível carregar seus dados agora.',
                                  style: TextStyle(color: _textSecondary),
                                ),
                              )
                            : Column(children: _linhasDados()),
                      ),

                      const SizedBox(height: 24),
                      const _SectionLabel('APARÊNCIA'),
                      const SizedBox(height: 8),
                      _SettingsCard(
                        child: ListenableBuilder(
                          listenable: themeNotifier,
                          builder: (context, _) => _SeletorTema(
                            modo: themeNotifier.themeMode,
                            onChanged: themeNotifier.setThemeMode,
                          ),
                        ),
                      ),

                      const SizedBox(height: 24),
                      const _SectionLabel('AJUDA'),
                      const SizedBox(height: 8),
                      _SettingsCard(
                        child: _SettingsTile(
                          icon: Icons.help_outline,
                          title: 'Como funciona',
                          onTap: _comoFunciona,
                        ),
                      ),

                      const SizedBox(height: 24),
                      const _SectionLabel('CONTA'),
                      const SizedBox(height: 8),
                      _SettingsCard(
                        child: _SettingsTile(
                          icon: Icons.logout_outlined,
                          iconColor: Colors.red.shade400,
                          title: 'Sair da conta',
                          titleColor: Colors.red.shade600,
                          onTap: _handleLogout,
                        ),
                      ),
                      const SizedBox(height: 24),
                      const Center(
                        child: Text(
                          '${AppStrings.appNomeDisplay} · versão 1.0.0',
                          style: TextStyle(color: _textSecondary, fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        // Faixa atrás da barra de status quando o cabeçalho já rolou.
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: topPadding,
          child: IgnorePointer(
            child: AnimatedOpacity(
              opacity: _cobrirStatusBar ? 1 : 0,
              duration: const Duration(milliseconds: 150),
              child: ColoredBox(
                color: Theme.of(context).scaffoldBackgroundColor,
              ),
            ),
          ),
        ),
      ],
    );
  }

  List<Widget> _linhasDados() {
    final linhas = <(IconData, String, String?)>[
      (Icons.phone_outlined, 'Telefone', Fmt.telefone(_campo('telefone'))),
    ];

    final endereco = [
      [_campo('endereco'), _campo('numero')].whereType<String>().join(', '),
      _campo('bairro'),
      [_campo('cidade'), _campo('estado')].whereType<String>().join(' - '),
    ].whereType<String>().where((s) => s.isNotEmpty).join(' · ');

    if (widget.isRestaurante) {
      linhas.add((Icons.location_on_outlined, 'Endereço', endereco));
    } else {
      final veiculo = [
        _campo('tipoVeiculo'),
        _campo('marcaModelo'),
        _campo('placa'),
      ].whereType<String>().join(' · ');
      linhas.addAll([
        (Icons.two_wheeler_outlined, 'Veículo', veiculo),
        (Icons.pix, 'Chave Pix', _campo('chavePix')),
        (Icons.map_outlined, 'Região de atuação', _campo('regiaoAtuacao')),
        (
          Icons.schedule_outlined,
          'Disponibilidade',
          _campo('horariosDisponiveis'),
        ),
        (Icons.home_outlined, 'Endereço', endereco),
      ]);
    }

    final widgets = <Widget>[];
    for (var i = 0; i < linhas.length; i++) {
      final (icon, label, valor) = linhas[i];
      if (i > 0) widgets.add(const Divider(height: 1, indent: 52));
      widgets.add(
        ListTile(
          dense: true,
          leading: Icon(icon, size: 20, color: _textSecondary),
          title: Text(
            label,
            style: const TextStyle(fontSize: 12, color: _textSecondary),
          ),
          subtitle: Text(
            (valor == null || valor.isEmpty) ? 'Não informado' : valor,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: (valor == null || valor.isEmpty) ? _textSecondary : null,
            ),
          ),
        ),
      );
    }
    return widgets;
  }
}

// ─── Editar perfil ───────────────────────────────────────────────────────────

class _EditarPerfilSheet extends StatefulWidget {
  const _EditarPerfilSheet({
    required this.perfil,
    required this.isRestaurante,
    required this.service,
  });

  final Map<String, dynamic> perfil;
  final bool isRestaurante;
  final PerfilService service;

  @override
  State<_EditarPerfilSheet> createState() => _EditarPerfilSheetState();
}

class _EditarPerfilSheetState extends State<_EditarPerfilSheet> {
  final _formKey = GlobalKey<FormState>();
  late final Map<String, TextEditingController> _ctrls;
  String? _tipoVeiculo;
  bool _salvando = false;

  static const _veiculos = ['Moto', 'Bike', 'Carro'];

  List<(String, String)> get _campos => widget.isRestaurante
      ? const [('nome', 'Nome do estabelecimento'), ('telefone', 'Telefone')]
      : const [
          ('nome', 'Nome completo'),
          ('telefone', 'Telefone'),
          ('marcaModelo', 'Marca / modelo do veículo'),
          ('placa', 'Placa'),
          ('chavePix', 'Chave Pix'),
          ('regiaoAtuacao', 'Região de atuação'),
          ('horariosDisponiveis', 'Disponibilidade (dias/horários)'),
        ];

  @override
  void initState() {
    super.initState();
    _ctrls = {
      for (final (chave, _) in _campos)
        chave: TextEditingController(
          text: widget.perfil[chave]?.toString() ?? '',
        ),
    };
    final tv = widget.perfil['tipoVeiculo']?.toString();
    _tipoVeiculo = _veiculos.contains(tv) ? tv : null;
  }

  @override
  void dispose() {
    for (final c in _ctrls.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _salvar() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _salvando = true);

    final campos = <String, dynamic>{};
    _ctrls.forEach((chave, c) {
      var v = c.text.trim();
      if (chave == 'telefone') v = v.replaceAll(RegExp(r'\D'), '');
      if (chave == 'placa') v = v.toUpperCase();
      final original = widget.perfil[chave]?.toString().trim() ?? '';
      if (v != original) campos[chave] = v;
    });
    if (!widget.isRestaurante &&
        _tipoVeiculo != null &&
        _tipoVeiculo != widget.perfil['tipoVeiculo']) {
      campos['tipoVeiculo'] = _tipoVeiculo;
    }

    if (campos.isEmpty) {
      Navigator.pop(context, false);
      return;
    }

    try {
      await widget.service.atualizarPerfil(campos);
      if (!mounted) return;
      Navigator.pop(context, true);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Dados atualizados!'),
          backgroundColor: _green,
        ),
      );
    } on TokenException catch (e) {
      if (mounted) await _sessaoExpirada(context, e.message);
    } on HttpException catch (e) {
      if (!mounted) return;
      setState(() => _salvando = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.message)));
    } catch (_) {
      if (!mounted) return;
      setState(() => _salvando = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Erro inesperado. Tente novamente.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.9,
        ),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E2540) : Colors.white,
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
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const _SheetHandle(),
                const SizedBox(height: 20),
                const Text(
                  'Editar dados',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 16),
                for (final (chave, label) in _campos) ...[
                  TextFormField(
                    controller: _ctrls[chave],
                    decoration: InputDecoration(labelText: label),
                    keyboardType: chave == 'telefone'
                        ? TextInputType.phone
                        : TextInputType.text,
                    textCapitalization: chave == 'placa'
                        ? TextCapitalization.characters
                        : TextCapitalization.sentences,
                    validator: chave == 'nome'
                        ? (v) => (v == null || v.trim().isEmpty)
                              ? 'Informe o nome'
                              : null
                        : null,
                  ),
                  const SizedBox(height: 12),
                  if (chave == 'telefone' && !widget.isRestaurante) ...[
                    DropdownButtonFormField<String>(
                      initialValue: _tipoVeiculo,
                      decoration: const InputDecoration(
                        labelText: 'Tipo de veículo',
                      ),
                      items: _veiculos
                          .map(
                            (v) => DropdownMenuItem(value: v, child: Text(v)),
                          )
                          .toList(),
                      onChanged: (v) => setState(() => _tipoVeiculo = v),
                    ),
                    const SizedBox(height: 12),
                  ],
                ],
                const SizedBox(height: 8),
                ElevatedButton(
                  onPressed: _salvando ? null : _salvar,
                  child: _salvando
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2.5,
                          ),
                        )
                      : const Text('Salvar'),
                ),
                TextButton(
                  onPressed: _salvando ? null : () => Navigator.pop(context),
                  child: const Text(
                    'Cancelar',
                    style: TextStyle(color: _textSecondary),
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

/// Tema do app: Sistema (segue o aparelho) · Claro · Escuro.
class _SeletorTema extends StatelessWidget {
  const _SeletorTema({required this.modo, required this.onChanged});

  final ThemeMode modo;
  final ValueChanged<ThemeMode> onChanged;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.palette_outlined,
                size: 22,
                color: isDark ? Colors.white70 : _navy,
              ),
              const SizedBox(width: 16),
              const Text(
                AppStrings.settingsTema,
                style: TextStyle(fontWeight: FontWeight.w500, fontSize: 15),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<ThemeMode>(
              segments: const [
                ButtonSegment(
                  value: ThemeMode.system,
                  icon: Icon(Icons.brightness_auto_outlined, size: 18),
                  label: Text(AppStrings.settingsTemaSistema),
                ),
                ButtonSegment(
                  value: ThemeMode.light,
                  icon: Icon(Icons.light_mode_outlined, size: 18),
                  label: Text(AppStrings.settingsModoClaro),
                ),
                ButtonSegment(
                  value: ThemeMode.dark,
                  icon: Icon(Icons.dark_mode_outlined, size: 18),
                  label: Text(AppStrings.settingsModoDark),
                ),
              ],
              selected: {modo},
              onSelectionChanged: (s) => onChanged(s.first),
              showSelectedIcon: false,
              style: SegmentedButton.styleFrom(
                selectedBackgroundColor: _orange,
                selectedForegroundColor: Colors.white,
                foregroundColor: isDark ? Colors.white70 : _navy,
                side: BorderSide(
                  color: isDark
                      ? const Color(0xFF2A3050)
                      : const Color(0xFFE0E5F5),
                ),
                visualDensity: VisualDensity.compact,
                textStyle: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
