import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Tema escolhido pelo usuário: seguir o aparelho (padrão), claro ou escuro.
class ThemeNotifier extends ChangeNotifier {
  static const _key = 'theme_mode';

  /// Chave antiga (bool) do interruptor claro/escuro — migrada no [load].
  static const _legacyKey = 'dark_mode';

  ThemeMode _themeMode = ThemeMode.system;
  ThemeMode get themeMode => _themeMode;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final salvo = prefs.getString(_key);
    if (salvo != null) {
      _themeMode = ThemeMode.values.firstWhere(
        (m) => m.name == salvo,
        orElse: () => ThemeMode.system,
      );
    } else if (prefs.getBool(_legacyKey) == true) {
      // Quem tinha ligado o modo escuro no interruptor antigo continua nele.
      _themeMode = ThemeMode.dark;
    }
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    if (mode == _themeMode) return;
    _themeMode = mode;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, mode.name);
    await prefs.remove(_legacyKey);
  }
}

class ThemeNotifierProvider extends InheritedNotifier<ThemeNotifier> {
  const ThemeNotifierProvider({
    super.key,
    required ThemeNotifier super.notifier,
    required super.child,
  });

  static ThemeNotifier of(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<ThemeNotifierProvider>()!
        .notifier!;
  }
}
