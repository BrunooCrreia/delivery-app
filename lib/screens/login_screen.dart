import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:transdelivery/core/theme/system_bars.dart';
import 'package:transdelivery/core/resources/app_strings.dart';
import 'package:transdelivery/services/auth_service.dart';
import 'package:transdelivery/services/auth_storage.dart';
import 'package:transdelivery/core/routes/app_routes.dart';
import 'package:transdelivery/theme/app_colors.dart';
import 'package:transdelivery/theme/app_theme.dart';
import 'package:transdelivery/theme/app_widgets.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _identifierController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  bool _rememberMe = false;
  bool _obscurePassword = true;
  String _errorMessage = '';

  @override
  void initState() {
    super.initState();
    _loadSavedCredentials();
  }

  Future<void> _loadSavedCredentials() async {
    final prefs = await SharedPreferences.getInstance();
    final email = prefs.getString('saved_email');
    final password = prefs.getString('saved_password');
    if (email != null) {
      setState(() {
        _identifierController.text = email;
        _passwordController.text = password ?? '';
        _rememberMe = true;
      });
    }
  }

  Future<void> _saveCredentials(String email, String password) async {
    final prefs = await SharedPreferences.getInstance();
    if (_rememberMe) {
      await prefs.setString('saved_email', email);
      await prefs.setString('saved_password', password);
    } else {
      await prefs.remove('saved_email');
      await prefs.remove('saved_password');
    }
  }

  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) return;
    // Referências pegas agora, com a tela ativa (depois dos awaits ela pode
    // já estar saindo).
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    final authService = AuthService();
    final email = _identifierController.text.trim();
    final password = _passwordController.text;
    final result = await authService.login(email, password);

    if (!mounted) return;

    setState(() {
      _isLoading = false;
      _errorMessage = result.success ? '' : result.message;
    });

    if (result.success && result.token != null) {
      await AuthStorage().saveSession(token: result.token!, user: result.user);
      await _saveCredentials(email, password);
      if (!mounted) return;

      messenger.showSnackBar(
        const SnackBar(content: Text(AppStrings.bemVindo)),
      );
      navigator.pushReplacementNamed(AppRoutes.home);
    }
  }

  @override
  void dispose() {
    _identifierController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppBackground(
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemBars.sobreEscuro,
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // ── Logo + título ──
                      const _LoginHeader(),
                      const SizedBox(height: 32),

                      // ── Card do formulário ──
                      AppCard(
                        radius: 20,
                        padding: const EdgeInsets.fromLTRB(24, 28, 24, 28),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Eyebrow('Área do parceiro'),
                            const SizedBox(height: 8),
                            const AppTitle('Acesse sua conta'),
                            const SizedBox(height: 6),
                            Text(
                              'Entre para ver vagas disponíveis',
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(color: AppColors.muted),
                            ),

                            if (_errorMessage.isNotEmpty) ...[
                              const SizedBox(height: 16),
                              _ErrorBanner(message: _errorMessage),
                            ],

                            const SizedBox(height: 20),
                            Form(
                              key: _formKey,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  AppField(
                                    label: AppStrings.email,
                                    child: TextFormField(
                                      controller: _identifierController,
                                      keyboardType: TextInputType.emailAddress,
                                      textInputAction: TextInputAction.next,
                                      decoration: const InputDecoration(
                                        hintText: 'voce@email.com',
                                        prefixIcon: Icon(Icons.mail_outline),
                                      ),
                                      validator: (value) {
                                        if (value == null ||
                                            value.trim().isEmpty) {
                                          return AppStrings
                                              .informeEmailOuTelefone;
                                        }
                                        return null;
                                      },
                                    ),
                                  ),
                                  const SizedBox(height: 14),

                                  AppField(
                                    label: AppStrings.senha,
                                    child: TextFormField(
                                      controller: _passwordController,
                                      obscureText: _obscurePassword,
                                      textInputAction: TextInputAction.done,
                                      onFieldSubmitted: (_) => _handleLogin(),
                                      decoration: InputDecoration(
                                        hintText: '••••••',
                                        prefixIcon: const Icon(
                                          Icons.lock_outline,
                                        ),
                                        suffixIcon: IconButton(
                                          icon: Icon(
                                            _obscurePassword
                                                ? Icons.visibility_outlined
                                                : Icons.visibility_off_outlined,
                                            size: 20,
                                          ),
                                          onPressed: () => setState(
                                            () => _obscurePassword =
                                                !_obscurePassword,
                                          ),
                                        ),
                                      ),
                                      validator: (value) {
                                        if (value == null || value.isEmpty) {
                                          return AppStrings.informeSuaSenha;
                                        }
                                        if (value.length < 6) {
                                          return AppStrings.senhaMinCaracteres;
                                        }
                                        return null;
                                      },
                                    ),
                                  ),

                                  // Lembrar + esqueci
                                  const SizedBox(height: 8),
                                  Row(
                                    children: [
                                      Transform.scale(
                                        scale: 0.85,
                                        child: Checkbox(
                                          value: _rememberMe,
                                          onChanged: (v) => setState(
                                            () => _rememberMe = v ?? false,
                                          ),
                                          materialTapTargetSize:
                                              MaterialTapTargetSize.shrinkWrap,
                                        ),
                                      ),
                                      const Text(
                                        AppStrings.lembrarSenha,
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: AppColors.muted,
                                        ),
                                      ),
                                      const Spacer(),
                                      // Link: ciano, como no site.
                                      TextButton(
                                        onPressed: () =>
                                            ScaffoldMessenger.of(
                                              context,
                                            ).showSnackBar(
                                              const SnackBar(
                                                content: Text(
                                                  AppStrings
                                                      .recuperacaoNaoImplementado,
                                                ),
                                              ),
                                            ),
                                        style: _estiloLink,
                                        child: const Text(
                                          AppStrings.esqueciSenha,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 16),

                                  // Botão entrar (primário do tema)
                                  ElevatedButton(
                                    onPressed: _isLoading ? null : _handleLogin,
                                    child: _isLoading
                                        ? const SizedBox(
                                            height: 20,
                                            width: 20,
                                            child: CircularProgressIndicator(
                                              color: Colors.white,
                                              strokeWidth: 2.5,
                                            ),
                                          )
                                        : const Text(AppStrings.entrar),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                      // ── Link de cadastro ──
                      const SizedBox(height: 24),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text(
                            AppStrings.naoTemConta,
                            style: TextStyle(
                              color: AppColors.muted,
                              fontSize: 14,
                            ),
                          ),
                          TextButton(
                            onPressed: () => Navigator.of(
                              context,
                            ).pushNamed(AppRoutes.registerType),
                            style: _estiloLink,
                            child: const Text(AppStrings.criarConta),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Links de texto (ciano, sem padding de botão).
final ButtonStyle _estiloLink = AppButtonStyles.ghost.copyWith(
  foregroundColor: const WidgetStatePropertyAll(AppColors.cyan),
  padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 6)),
  minimumSize: const WidgetStatePropertyAll(Size.zero),
  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
  textStyle: const WidgetStatePropertyAll(
    TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
  ),
);

// ─── Header (logo + nome) ─────────────────────────────────────────────────────

class _LoginHeader extends StatelessWidget {
  const _LoginHeader();

  @override
  Widget build(BuildContext context) {
    return const Column(
      children: [
        AppIconBlock(Icons.directions_bike_outlined, size: 72),
        SizedBox(height: 18),
        AppTitle('TransDelivery', estilo: _tituloGrande),
        SizedBox(height: 8),
        Eyebrow('Vagas de entrega na palma da mão'),
      ],
    );
  }

  static TextStyle? _tituloGrande(TextTheme t) => t.displaySmall;
}

// ─── Banner de erro ───────────────────────────────────────────────────────────

class _ErrorBanner extends StatelessWidget {
  final String message;
  const _ErrorBanner({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: AppColors.red.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.red.withValues(alpha: 0.6)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: AppColors.red,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(color: AppColors.red, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}
