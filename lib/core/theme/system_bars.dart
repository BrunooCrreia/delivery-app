import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Estilo da barra de status (hora, bateria…) por tipo de fundo.
///
/// Uso: envolver o widget que fica atrás da barra de status com
/// `AnnotatedRegion<SystemUiOverlayStyle>(value: SystemBars.sobreEscuro, …)`.
/// O Flutter aplica o estilo da região que estiver no topo da tela, então
/// cada aba/cabeçalho decide a cor dos ícones.
class SystemBars {
  SystemBars._();

  /// Fundo escuro (cabeçalho azul-marinho, login, mapa no tema escuro):
  /// ícones brancos.
  static const sobreEscuro = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light, // Android
    statusBarBrightness: Brightness.dark, // iOS
  );

  /// Fundo claro (mapa no tema claro, telas brancas): ícones escuros.
  static const sobreClaro = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
    statusBarBrightness: Brightness.light,
  );

  static SystemUiOverlayStyle paraFundo({required bool escuro}) =>
      escuro ? sobreEscuro : sobreClaro;
}
