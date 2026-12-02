part of '../home_screen.dart';

// ─── Detalhe de agendamento (entregador e restaurante) ───────────────────────

void _showAgendamentoSheet(
  BuildContext context,
  AgendamentoEntity agendamento, {
  bool visaoRestaurante = false,
}) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _AgendamentoDetailSheet(
      agendamento: agendamento,
      visaoRestaurante: visaoRestaurante,
    ),
  );
}

class _AgendamentoDetailSheet extends StatefulWidget {
  const _AgendamentoDetailSheet({
    required this.agendamento,
    required this.visaoRestaurante,
  });

  final AgendamentoEntity agendamento;

  /// true: restaurante olhando quem vem trabalhar (mostra o entregador e
  /// permite concluir). false: entregador olhando o próprio turno.
  final bool visaoRestaurante;

  @override
  State<_AgendamentoDetailSheet> createState() =>
      _AgendamentoDetailSheetState();
}

class _AgendamentoDetailSheetState extends State<_AgendamentoDetailSheet> {
  final AgendamentoService _service = AgendamentoService();
  bool _processando = false;

  Future<void> _executar({
    required String titulo,
    required String mensagem,
    required String confirmar,
    required bool destrutivo,
    required Future<AgendamentoEntity> Function(int id) acao,
    required String sucesso,
  }) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(titulo),
        content: Text(mensagem),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Voltar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              confirmar,
              style: TextStyle(color: destrutivo ? Colors.red : _green),
            ),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    setState(() => _processando = true);
    try {
      await acao(widget.agendamento.id!);
      if (!mounted) return;
      AppEvents.notificarDadosAlterados();
      Navigator.pop(context);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(sucesso), backgroundColor: _green));
    } on TokenException catch (e) {
      if (mounted) await _sessaoExpirada(context, e.message);
    } on AgendamentoNaoEncontradoException catch (e) {
      _falha(e.message);
    } on AgendamentoConflitadoException catch (e) {
      _falha(e.message);
    } on HttpException catch (e) {
      _falha(e.message);
    } catch (_) {
      _falha('Erro inesperado. Tente novamente.');
    }
  }

  void _falha(String msg) {
    if (!mounted) return;
    setState(() => _processando = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  void _cancelar() => _executar(
    titulo: 'Cancelar turno',
    mensagem: widget.visaoRestaurante
        ? 'O entregador será removido deste turno e a vaga volta a ficar '
              'aberta para outros entregadores.'
        : 'A vaga volta a ficar disponível para outros entregadores. '
              'Cancelamentos em cima da hora prejudicam o restaurante.',
    confirmar: 'Cancelar turno',
    destrutivo: true,
    acao: _service.cancelarAgendamento,
    sucesso: 'Turno cancelado.',
  );

  void _concluir() => _executar(
    titulo: 'Concluir turno',
    mensagem: 'Confirma que o entregador realizou este turno?',
    confirmar: 'Concluir',
    destrutivo: false,
    acao: _service.concluirAgendamento,
    sucesso: 'Turno concluído!',
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF1E2540) : Colors.white;
    final textPrimary = isDark ? Colors.white : const Color(0xFF0A0E1A);

    final a = widget.agendamento;
    final vaga = a.vaga;
    final motoboy = a.motoboy;
    final endereco = vaga?.restaurante?.enderecoResumido ?? '';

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

            Row(
              children: [
                widget.visaoRestaurante
                    ? const _IconAvatar(icon: Icons.two_wheeler)
                    : _RestaurantAvatar(name: vaga?.restaurante?.nome ?? '?'),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.visaoRestaurante
                            ? (motoboy?.nome ?? 'Entregador confirmado')
                            : (vaga?.restaurante?.nome ?? 'Restaurante'),
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                          color: textPrimary,
                        ),
                      ),
                      Text(
                        widget.visaoRestaurante ? 'Entregador' : 'Restaurante',
                        style: const TextStyle(
                          color: _textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                _AgendamentoStatusChip(agendamento: a),
              ],
            ),
            const SizedBox(height: 16),
            Divider(
              color: isDark ? const Color(0xFF2A3050) : const Color(0xFFE8EDF8),
            ),
            const SizedBox(height: 16),

            if (vaga != null) ...[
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
                label: widget.visaoRestaurante
                    ? 'Valor a pagar'
                    : 'Você recebe',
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
              if (!widget.visaoRestaurante && endereco.isNotEmpty) ...[
                const SizedBox(height: 12),
                _InfoTile(
                  icon: Icons.location_on_outlined,
                  label: 'Endereço',
                  value: endereco,
                  isDark: isDark,
                ),
              ],
            ],

            // Dados do entregador (visão do restaurante)
            if (widget.visaoRestaurante) ...[
              const SizedBox(height: 12),
              if (motoboy != null) ...[
                if ((motoboy.telefone ?? '').isNotEmpty)
                  _CopiavelTile(
                    icon: Icons.phone_outlined,
                    label: 'Telefone',
                    valor: Fmt.telefone(motoboy.telefone),
                    isDark: isDark,
                  ),
                const SizedBox(height: 12),
                _InfoTile(
                  icon: Icons.two_wheeler_outlined,
                  label: 'Veículo',
                  value: motoboy.veiculoDescricao,
                  isDark: isDark,
                ),
              ] else
                const _AvisoBox(
                  icon: Icons.info_outline,
                  texto:
                      'Os dados do entregador aparecem aqui quando o servidor '
                      'passar a enviá-los.',
                ),
            ],
            const SizedBox(height: 24),

            // Ações
            if (!widget.visaoRestaurante && vaga != null && a.isAtivo) ...[
              _IrButton(vaga: vaga, expandido: true),
              const SizedBox(height: 8),
            ],
            if (a.id != null && widget.visaoRestaurante && a.podeConcluir) ...[
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _processando ? null : _concluir,
                  icon: const Icon(Icons.check_circle_outline),
                  label: const Text('Marcar como concluído'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _green,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],
            if (a.id != null && a.podeCancelar)
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _processando ? null : _cancelar,
                  icon: _processando
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.event_busy_outlined),
                  label: const Text('Cancelar turno'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.red.shade400,
                    side: BorderSide(color: Colors.red.shade200),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              )
            else if (a.isAtivo &&
                (vaga?.jaComecou ?? false) &&
                !(vaga?.jaTerminou ?? false))
              const _AvisoBox(
                icon: Icons.timelapse,
                texto: 'Turno em andamento.',
              ),
            const SizedBox(height: 4),
            Center(
              child: TextButton(
                onPressed: _processando ? null : () => Navigator.pop(context),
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

/// InfoTile com botão de copiar (telefone do entregador).
class _CopiavelTile extends StatelessWidget {
  const _CopiavelTile({
    required this.icon,
    required this.label,
    required this.valor,
    required this.isDark,
  });

  final IconData icon;
  final String label;
  final String valor;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _InfoTile(
            icon: icon,
            label: label,
            value: valor,
            isDark: isDark,
          ),
        ),
        IconButton(
          tooltip: 'Copiar',
          icon: const Icon(Icons.copy, size: 18, color: _textSecondary),
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: valor));
            if (context.mounted) {
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(const SnackBar(content: Text('Copiado!')));
            }
          },
        ),
      ],
    );
  }
}
