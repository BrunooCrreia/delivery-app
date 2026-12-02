import 'package:flutter/material.dart';

/// Paleta do TransDelivery — a mesma do site: azul-marinho escuro, azul vivo
/// como cor principal e dourado nos destaques.
///
/// Use sempre estas constantes (ou `Theme.of(context)`) em vez de escrever
/// `Color(0x…)` nas telas.
class AppColors {
  AppColors._();

  // ── Fundos ────────────────────────────────────────────────────────────────
  /// Fundo do app (scaffoldBackgroundColor).
  static const Color bg = Color(0xFF070E26);

  /// AppBar, barras e fundo dos campos de texto.
  static const Color navy = Color(0xFF0A1230);

  /// Superfície dos cards (surface).
  static const Color card = Color(0xFF0E1A40);

  // ── Marca ─────────────────────────────────────────────────────────────────
  /// Cor primária: botões principais, foco, ícones de destaque.
  static const Color blue = Color(0xFF1E7BFF);

  /// Azul do botão primário quando pressionado.
  static const Color blueHover = Color(0xFF3A8CFF);

  /// Variação escura do azul (primaryContainer).
  static const Color blueDark = Color(0xFF124FAF);

  /// Cor secundária: links, botões com contorno, anel de foco.
  static const Color cyan = Color(0xFF4FC3FF);

  /// Destaques: eyebrows, chips selecionados, selos.
  static const Color gold = Color(0xFFF5B301);

  // ── Texto ─────────────────────────────────────────────────────────────────
  /// Texto principal (onSurface).
  static const Color text = Color(0xFFEAF0FF);

  /// Texto secundário, legendas, ícones inativos.
  static const Color muted = Color(0xFF9FB0D8);

  // ── Estados ───────────────────────────────────────────────────────────────
  /// Sucesso e WhatsApp.
  static const Color green = Color(0xFF25D366);

  /// Verde pressionado.
  static const Color greenHover = Color(0xFF3EE07A);

  /// Texto sobre o verde.
  static const Color onGreen = Color(0xFF06240F);

  /// Erro e ações perigosas.
  static const Color red = Color(0xFFFF5D6C);

  /// Vermelho pressionado.
  static const Color redHover = Color(0xFFFF7480);

  // ── Derivadas (usadas em vários lugares) ──────────────────────────────────
  /// Borda dos cards: blue com 20%.
  static const Color cardBorder = Color(0x331E7BFF);

  /// Contorno geral (outline): blue com 25%.
  static const Color outline = Color(0x401E7BFF);

  /// Gradiente dos cards, de cima para baixo.
  static const LinearGradient cardGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF0F1D47), Color(0xFF0A1434)],
  );
}
