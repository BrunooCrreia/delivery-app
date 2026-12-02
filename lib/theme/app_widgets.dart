import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_theme.dart';

/// Fundo das telas: cor sólida [AppColors.bg] com um brilho azul suave no
/// canto superior direito. Envolva o Scaffold e deixe o Scaffold transparente:
///
/// ```dart
/// AppBackground(
///   child: Scaffold(backgroundColor: Colors.transparent, body: …),
/// )
/// ```
class AppBackground extends StatelessWidget {
  const AppBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(color: AppColors.bg),
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment.topRight,
            radius: 1.1,
            colors: [Color(0x381E7BFF), Color(0x001E7BFF)], // blue 22% → 0
          ),
        ),
        child: child,
      ),
    );
  }
}

/// Texto pequeno dourado acima dos títulos ("VAGAS PERTO DE VOCÊ").
class Eyebrow extends StatelessWidget {
  const Eyebrow(this.texto, {super.key, this.cor});

  final String texto;
  final Color? cor;

  @override
  Widget build(BuildContext context) {
    return Text(
      texto.toUpperCase(),
      style: AppTheme.eyebrow.copyWith(color: cor),
    );
  }
}

/// Título em Anton, sempre em maiúsculas. [estilo] escolhe o tamanho do
/// TextTheme (padrão: headlineMedium).
class AppTitle extends StatelessWidget {
  const AppTitle(
    this.texto, {
    super.key,
    this.estilo,
    this.maxLines,
    this.textAlign,
  });

  final String texto;
  final TextStyle? Function(TextTheme)? estilo;
  final int? maxLines;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Text(
      texto.toUpperCase(),
      maxLines: maxLines,
      overflow: maxLines == null ? null : TextOverflow.ellipsis,
      textAlign: textAlign,
      style: (estilo?.call(tt)) ?? tt.headlineMedium,
    );
  }
}

/// Card com o gradiente, a borda azul e a sombra do site. Com [onTap], ganha
/// o efeito de toque.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.margin,
    this.radius = 16,
    this.onTap,
    this.sombra = true,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final double radius;
  final VoidCallback? onTap;
  final bool sombra;

  @override
  Widget build(BuildContext context) {
    final conteudo = Padding(padding: padding, child: child);
    return Container(
      margin: margin,
      decoration: AppTheme.cardDecoration(radius: radius, sombra: sombra),
      child: onTap == null
          ? conteudo
          : Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: onTap,
                borderRadius: BorderRadius.circular(radius),
                child: conteudo,
              ),
            ),
    );
  }
}

/// Ícone em bloco: quadrado 40×40, raio 12, fundo azul, ícone branco e
/// brilho azul.
class AppIconBlock extends StatelessWidget {
  const AppIconBlock(
    this.icon, {
    super.key,
    this.size = 40,
    this.cor = AppColors.blue,
  });

  final IconData icon;
  final double size;
  final Color cor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: cor,
        borderRadius: BorderRadius.circular(size * 0.3),
        boxShadow: [
          BoxShadow(
            color: cor.withValues(alpha: 0.35),
            offset: const Offset(0, 6),
            blurRadius: 18,
          ),
        ],
      ),
      child: Icon(icon, color: Colors.white, size: size * 0.5),
    );
  }
}

/// Campo com o rótulo acima (14px, semibold, 6px até o campo).
class AppField extends StatelessWidget {
  const AppField({super.key, required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: AppTheme.fieldLabel),
        const SizedBox(height: 6),
        child,
      ],
    );
  }
}
