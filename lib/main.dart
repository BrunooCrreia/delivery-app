import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'services/auth_storage.dart';
import 'core/resources/app_strings.dart';
import 'core/routes/app_router.dart';
import 'theme/app_theme.dart';

void main() {
  // Barra de status transparente (sem a faixa cinza por cima do mapa e dos
  // cabeçalhos). A cor dos ícones é decidida por tela com AnnotatedRegion —
  // ver core/theme/system_bars.dart.
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(statusBarColor: Colors.transparent),
  );
  runApp(const TransDeliveryApp());
}

class TransDeliveryApp extends StatelessWidget {
  const TransDeliveryApp({super.key});

  // Tema único, escuro, igual ao site (lib/theme/). Criado uma vez: o
  // google_fonts monta os estilos na primeira chamada.
  static final _tema = AppTheme.dark;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: AppStrings.appNomeDisplay,
      theme: _tema,
      darkTheme: _tema,
      themeMode: ThemeMode.dark,
      initialRoute: '/',
      routes: {'/': (context) => const AuthGate(), ...AppRouter.routes},
    );
  }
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
