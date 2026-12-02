import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'services/auth_storage.dart';
import 'core/resources/app_strings.dart';
import 'core/routes/app_router.dart';
import 'core/theme/theme_notifier.dart';

void main() {
  // Barra de status transparente (sem a faixa cinza por cima do mapa e dos
  // cabeçalhos). A cor dos ícones é decidida por tela com AnnotatedRegion —
  // ver core/theme/system_bars.dart.
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(statusBarColor: Colors.transparent),
  );
  runApp(const TransDeliveryApp());
}

// ─── Paleta de marca ─────────────────────────────────────────────────────────
const _kNavy = Color(0xFF0D1B3E);
const _kOrange = Color(0xFFFF6B35);
const _kGreen = Color(0xFF22C55E);

class TransDeliveryApp extends StatefulWidget {
  const TransDeliveryApp({super.key});

  @override
  State<TransDeliveryApp> createState() => _TransDeliveryAppState();
}

class _TransDeliveryAppState extends State<TransDeliveryApp> {
  final _themeNotifier = ThemeNotifier();

  @override
  void initState() {
    super.initState();
    _themeNotifier.load();
  }

  @override
  void dispose() {
    _themeNotifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ThemeNotifierProvider(
      notifier: _themeNotifier,
      child: ListenableBuilder(
        listenable: _themeNotifier,
        builder: (context, _) => MaterialApp(
          debugShowCheckedModeBanner: false,
          title: AppStrings.appNomeDisplay,
          themeMode: _themeNotifier.themeMode,
          theme: _buildLightTheme(),
          darkTheme: _buildDarkTheme(),
          initialRoute: '/',
          routes: {'/': (context) => const AuthGate(), ...AppRouter.routes},
        ),
      ),
    );
  }
}

ThemeData _buildLightTheme() {
  return ThemeData(
    useMaterial3: true,
    colorScheme: const ColorScheme.light(
      primary: _kNavy,
      onPrimary: Colors.white,
      primaryContainer: Color(0xFF1A2D52),
      onPrimaryContainer: Colors.white,
      secondary: _kOrange,
      onSecondary: Colors.white,
      secondaryContainer: Color(0xFFFFEDE6),
      onSecondaryContainer: Color(0xFF3D1A00),
      tertiary: _kGreen,
      onTertiary: Colors.white,
      tertiaryContainer: Color(0xFFDCFCE7),
      onTertiaryContainer: Color(0xFF14532D),
      error: Color(0xFFDC2626),
      onError: Colors.white,
      errorContainer: Color(0xFFFFEBEB),
      onErrorContainer: Color(0xFFDC2626),
      outline: Color(0xFFCBD3E8),
      outlineVariant: Color(0xFFE0E5F5),
      surface: Colors.white,
      onSurface: Color(0xFF0A0E1A),
      surfaceContainerHighest: Color(0xFFF0F4FF),
      onSurfaceVariant: Color(0xFF6B7A9E),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: _kNavy,
      foregroundColor: Colors.white,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        color: Colors.white,
        fontSize: 20,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
      ),
      iconTheme: IconThemeData(color: Colors.white),
      actionsIconTheme: IconThemeData(color: Colors.white),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: _kOrange,
        foregroundColor: Colors.white,
        elevation: 0,
        shadowColor: Colors.transparent,
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: _kNavy,
        side: const BorderSide(color: Color(0xFFCBD3E8)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: _kOrange),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: const Color(0xFFF0F4FF),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFCBD3E8)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFCBD3E8)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _kNavy, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFDC2626)),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFDC2626), width: 2),
      ),
      labelStyle: const TextStyle(color: Color(0xFF6B7A9E), fontSize: 14),
      hintStyle: const TextStyle(color: Color(0xFFB0BACE)),
      prefixIconColor: const Color(0xFF6B7A9E),
    ),
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) return _kOrange;
        return null;
      }),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) return Colors.white;
        return null;
      }),
      trackColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) return _kGreen;
        return null;
      }),
    ),
    dividerTheme: const DividerThemeData(
      color: Color(0xFFE0E5F5),
      thickness: 1,
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: _kNavy,
      contentTextStyle: const TextStyle(color: Colors.white),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      behavior: SnackBarBehavior.floating,
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: _kOrange),
  );
}

ThemeData _buildDarkTheme() {
  return ThemeData(
    useMaterial3: true,
    colorScheme: const ColorScheme.dark(
      primary: Color(0xFF6B9FD4),
      onPrimary: Color(0xFF0D1B3E),
      primaryContainer: Color(0xFF1A2D52),
      onPrimaryContainer: Color(0xFFB8D4F0),
      secondary: Color(0xFFFF8A65),
      onSecondary: Color(0xFF3D1A00),
      secondaryContainer: Color(0xFF5D2B00),
      onSecondaryContainer: Color(0xFFFFD5C2),
      tertiary: Color(0xFF34D399),
      onTertiary: Color(0xFF064E3B),
      surface: Color(0xFF141929),
      onSurface: Color(0xFFE8EDF8),
      surfaceContainerHighest: Color(0xFF1E2540),
      onSurfaceVariant: Color(0xFF8A97B8),
      outline: Color(0xFF3A4568),
      outlineVariant: Color(0xFF252B3E),
      error: Color(0xFFEF5350),
      onError: Color(0xFF690005),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Color(0xFF0A1228),
      foregroundColor: Colors.white,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        color: Colors.white,
        fontSize: 20,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
      ),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: const Color(0xFF1E2540),
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: _kOrange,
        foregroundColor: Colors.white,
        elevation: 0,
        shadowColor: Colors.transparent,
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: _kOrange),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: const Color(0xFF1E2540),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFF3A4568)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFF3A4568)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFF6B9FD4), width: 2),
      ),
      labelStyle: const TextStyle(color: Color(0xFF8A97B8), fontSize: 14),
      hintStyle: const TextStyle(color: Color(0xFF5A6580)),
      prefixIconColor: const Color(0xFF8A97B8),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) return Colors.white;
        return null;
      }),
      trackColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) return _kGreen;
        return null;
      }),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: const Color(0xFF1E2540),
      contentTextStyle: const TextStyle(color: Colors.white),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      behavior: SnackBarBehavior.floating,
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: _kOrange),
  );
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String?>(
      future: _checkTokenAndNavigate(),
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasData &&
            snapshot.data != null &&
            snapshot.data!.isNotEmpty) {
          return const HomeScreen();
        }

        return const LoginScreen();
      },
    );
  }

  Future<String?> _checkTokenAndNavigate() async {
    final storage = AuthStorage();
    final token = await storage.getToken();

    if (token == null || token.isEmpty) {
      return null;
    }

    final isValid = await storage.isTokenValid();
    if (!isValid) {
      await storage.logout();
      return null;
    }

    return token;
  }
}
