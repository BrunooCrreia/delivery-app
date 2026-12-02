import 'package:flutter/foundation.dart';

/// Barramento simples de eventos do app.
///
/// As abas da HomeScreen vivem num IndexedStack (cada uma com seu próprio
/// estado), então quando uma ação numa aba muda dados que outra mostra —
/// ex.: o entregador agenda uma vaga no mapa e a aba Agenda precisa
/// recarregar — quem fez a ação chama [AppEvents.notificarDadosAlterados] e
/// as abas interessadas escutam [AppEvents.dadosAlterados].
class AppEvents {
  AppEvents._();

  static final ValueNotifier<int> dadosAlterados = ValueNotifier<int>(0);

  static void notificarDadosAlterados() => dadosAlterados.value++;
}
