import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

/// Tema escuro do TransDelivery, igual ao site.
///
/// - Títulos (display/headline): Anton. O Flutter não deixa um TextStyle
///   forçar maiúsculas, então passe o texto já em maiúsculas
///   (`'vagas'.toUpperCase()`) ou use [AppTitle].
/// - Corpo, botões e campos: Archivo.
/// - Variações de botão que não são o padrão do tema: [AppButtonStyles].
class AppTheme {
  AppTheme._();

  // ── Tipografia ────────────────────────────────────────────────────────────

  /// Base dos títulos: Anton, letter-spacing 0.5, altura 1.05.
  static TextStyle _anton(double size) => GoogleFonts.anton(
    fontSize: size,
    letterSpacing: 0.5,
    height: 1.05,
    color: AppColors.text,
  );

  /// Texto pequeno acima dos títulos ("eyebrow"). Passe em maiúsculas ou use
  /// o widget `Eyebrow`.
  static TextStyle get eyebrow => GoogleFonts.archivo(
    fontSize: 11,
    fontWeight: FontWeight.w700,
    letterSpacing: 2.2,
    color: AppColors.gold,
  );

  /// Rótulo acima do campo de texto (ver `AppField`).
  static TextStyle get fieldLabel => GoogleFonts.archivo(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    color: AppColors.text,
  );

  static TextTheme _textTheme() {
    final base = GoogleFonts.archivoTextTheme(
      ThemeData(brightness: Brightness.dark).textTheme,
    ).apply(bodyColor: AppColors.text, displayColor: AppColors.text);

    return base.copyWith(
      displayLarge: _anton(57),
      displayMedium: _anton(45),
      displaySmall: _anton(36),
      headlineLarge: _anton(32),
      headlineMedium: _anton(28),
      headlineSmall: _anton(24),
      bodySmall: base.bodySmall?.copyWith(color: AppColors.muted),
    );
  }

  // ── Sombras e decorações ──────────────────────────────────────────────────

  /// Sombra dos cards: preta 25%, offset (0, 12), blur 30.
  static const List<BoxShadow> cardShadow = [
    BoxShadow(color: Color(0x40000000), offset: Offset(0, 12), blurRadius: 30),
  ];

  /// Card padrão: raio 16, borda 1px blue 20%, gradiente e sombra.
  static BoxDecoration cardDecoration({
    double radius = 16,
    bool sombra = true,
  }) => BoxDecoration(
    gradient: AppColors.cardGradient,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: AppColors.cardBorder),
    boxShadow: sombra ? cardShadow : null,
  );

  // ── ThemeData ─────────────────────────────────────────────────────────────

  static ThemeData get dark {
    final textTheme = _textTheme();
    final archivo = GoogleFonts.archivo().fontFamily;

    const colorScheme = ColorScheme(
      brightness: Brightness.dark,
      primary: AppColors.blue,
      onPrimary: Colors.white,
      primaryContainer: AppColors.blueDark,
      onPrimaryContainer: Colors.white,
      secondary: AppColors.cyan,
      onSecondary: AppColors.bg,
      tertiary: AppColors.gold,
      onTertiary: AppColors.bg,
      surface: AppColors.card,
      onSurface: AppColors.text,
      onSurfaceVariant: AppColors.muted,
      surfaceContainerLowest: AppColors.bg,
      surfaceContainerLow: AppColors.navy,
      surfaceContainer: AppColors.navy,
      surfaceContainerHigh: AppColors.card,
      surfaceContainerHighest: AppColors.card,
      error: AppColors.red,
      onError: Colors.white,
      outline: AppColors.outline,
      outlineVariant: AppColors.cardBorder,
    );

    final campoBorda = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: AppColors.blue.withValues(alpha: 0.25)),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: colorScheme,
      fontFamily: archivo,
      textTheme: textTheme,
      scaffoldBackgroundColor: AppColors.bg,
      canvasColor: AppColors.navy,
      dividerTheme: const DividerThemeData(
        color: AppColors.cardBorder,
        thickness: 1,
      ),
      iconTheme: const IconThemeData(color: AppColors.muted),

      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.navy,
        foregroundColor: AppColors.text,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: _anton(22),
        iconTheme: const IconThemeData(color: AppColors.text),
      ),

      cardTheme: CardThemeData(
        color: AppColors.card,
        surfaceTintColor: Colors.transparent,
        shadowColor: const Color(0x40000000),
        elevation: 0,
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.cardBorder),
        ),
      ),

      elevatedButtonTheme: ElevatedButtonThemeData(
        style: AppButtonStyles.primary,
      ),
      filledButtonTheme: FilledButtonThemeData(style: AppButtonStyles.primary),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: AppButtonStyles.outline,
      ),
      textButtonTheme: TextButtonThemeData(style: AppButtonStyles.ghost),

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.navy.withValues(alpha: 0.8),
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 10,
        ),
        hintStyle: GoogleFonts.archivo(
          fontSize: 14,
          color: AppColors.muted.withValues(alpha: 0.6),
        ),
        // Rótulo fica acima do campo (AppField); o labelText interno, se
        // alguém usar, segue o mesmo estilo.
        labelStyle: GoogleFonts.archivo(fontSize: 14, color: AppColors.muted),
        floatingLabelStyle: AppTheme.fieldLabel,
        prefixIconColor: AppColors.muted,
        suffixIconColor: AppColors.muted,
        border: campoBorda,
        enabledBorder: campoBorda,
        disabledBorder: campoBorda,
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.blue, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: AppColors.red.withValues(alpha: 0.7)),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.red, width: 2),
        ),
        errorStyle: GoogleFonts.archivo(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: AppColors.red,
        ),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: AppColors.blue,
        selectionColor: AppColors.blue.withValues(alpha: 0.35),
        selectionHandleColor: AppColors.blue,
      ),

      chipTheme: ChipThemeData(
        shape: const StadiumBorder(),
        // 12×4 no total: 4 do chip + 8 do rótulo de cada lado.
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        labelPadding: const EdgeInsets.symmetric(horizontal: 8),
        showCheckmark: false,
        labelStyle: GoogleFonts.archivo(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: AppColors.text,
        ),
        secondaryLabelStyle: GoogleFonts.archivo(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: AppColors.gold,
        ),
        color: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected)
              ? AppColors.gold.withValues(alpha: 0.10)
              : AppColors.navy.withValues(alpha: 0.7),
        ),
        side: WidgetStateBorderSide.resolveWith(
          (s) => BorderSide(
            color: s.contains(WidgetState.selected)
                ? AppColors.gold.withValues(alpha: 0.7)
                : AppColors.blue.withValues(alpha: 0.3),
          ),
        ),
      ),

      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.card,
        contentTextStyle: GoogleFonts.archivo(
          fontSize: 14,
          color: AppColors.text,
        ),
        actionTextColor: AppColors.cyan,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: AppColors.cardBorder),
        ),
      ),

      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.card,
        surfaceTintColor: Colors.transparent,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.card,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: GoogleFonts.archivo(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: AppColors.text,
        ),
        contentTextStyle: GoogleFonts.archivo(
          fontSize: 14,
          color: AppColors.muted,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.cardBorder),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: AppColors.card,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: AppColors.cardBorder),
        ),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? AppColors.blue : null,
        ),
        checkColor: const WidgetStatePropertyAll(Colors.white),
        side: const BorderSide(color: AppColors.muted),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? Colors.white : null,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? AppColors.blue : null,
        ),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.blue,
        linearTrackColor: AppColors.navy,
      ),
      listTileTheme: const ListTileThemeData(
        iconColor: AppColors.muted,
        textColor: AppColors.text,
      ),
    );
  }
}

/// Variações de botão. As padrão do tema: [primary] (ElevatedButton e
/// FilledButton), [outline] (OutlinedButton) e [ghost] (TextButton).
/// Para as outras, passe no `style:` — ex.: `style: AppButtonStyles.green`.
/// Versão pequena de qualquer uma: `AppButtonStyles.small(AppButtonStyles.green)`.
class AppButtonStyles {
  AppButtonStyles._();

  static const _padding = EdgeInsets.symmetric(horizontal: 20, vertical: 10);
  static const _paddingSmall = EdgeInsets.symmetric(
    horizontal: 14,
    vertical: 6,
  );

  static TextStyle _texto(double size) =>
      GoogleFonts.archivo(fontSize: size, fontWeight: FontWeight.w700);

  /// Botão sólido em pílula. A cor de fundo e a sombra colorida são
  /// desenhadas no backgroundBuilder: a sombra do Material (elevation) não
  /// aceita offset/blur exatos. Desabilitado = botão inteiro com 50%.
  static ButtonStyle _solido({
    required Color fundo,
    required Color pressionado,
    required Color texto,
    Color? brilho,
  }) {
    return ButtonStyle(
      padding: const WidgetStatePropertyAll(_padding),
      minimumSize: const WidgetStatePropertyAll(Size(48, 40)),
      shape: const WidgetStatePropertyAll(StadiumBorder()),
      textStyle: WidgetStatePropertyAll(_texto(14)),
      foregroundColor: WidgetStatePropertyAll(texto),
      iconColor: WidgetStatePropertyAll(texto),
      backgroundColor: const WidgetStatePropertyAll(Colors.transparent),
      overlayColor: const WidgetStatePropertyAll(Colors.transparent),
      shadowColor: const WidgetStatePropertyAll(Colors.transparent),
      elevation: const WidgetStatePropertyAll(0),
      splashFactory: NoSplash.splashFactory,
      backgroundBuilder: (context, states, child) {
        final desabilitado = states.contains(WidgetState.disabled);
        final apertado = states.contains(WidgetState.pressed);
        return Opacity(
          opacity: desabilitado ? 0.5 : 1,
          child: DecoratedBox(
            decoration: ShapeDecoration(
              shape: const StadiumBorder(),
              color: apertado ? pressionado : fundo,
              shadows: brilho == null || desabilitado
                  ? null
                  : [
                      BoxShadow(
                        color: brilho,
                        offset: const Offset(0, 8),
                        blurRadius: 22,
                      ),
                    ],
            ),
            child: child,
          ),
        );
      },
    );
  }

  /// Botão com contorno em pílula. Pressionado: fundo da cor com 10%.
  static ButtonStyle _contorno({
    required Color cor,
    required double alphaBorda,
  }) {
    Color meia(Color c, Set<WidgetState> s) =>
        s.contains(WidgetState.disabled) ? c.withValues(alpha: c.a * 0.5) : c;
    return ButtonStyle(
      padding: const WidgetStatePropertyAll(_padding),
      minimumSize: const WidgetStatePropertyAll(Size(48, 40)),
      shape: const WidgetStatePropertyAll(StadiumBorder()),
      textStyle: WidgetStatePropertyAll(_texto(14)),
      foregroundColor: WidgetStateProperty.resolveWith((s) => meia(cor, s)),
      iconColor: WidgetStateProperty.resolveWith((s) => meia(cor, s)),
      side: WidgetStateProperty.resolveWith(
        (s) => BorderSide(color: meia(cor.withValues(alpha: alphaBorda), s)),
      ),
      backgroundColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.pressed)
            ? cor.withValues(alpha: 0.10)
            : Colors.transparent,
      ),
      overlayColor: const WidgetStatePropertyAll(Colors.transparent),
      splashFactory: NoSplash.splashFactory,
    );
  }

  /// Primário: fundo blue, texto branco, brilho azul. Pressionado: blueHover.
  static final ButtonStyle primary = _solido(
    fundo: AppColors.blue,
    pressionado: AppColors.blueHover,
    texto: Colors.white,
    brilho: AppColors.blue.withValues(alpha: 0.35),
  );

  /// Verde/WhatsApp: fundo green, texto #06240F, brilho verde.
  static final ButtonStyle green = _solido(
    fundo: AppColors.green,
    pressionado: AppColors.greenHover,
    texto: AppColors.onGreen,
    brilho: AppColors.green.withValues(alpha: 0.30),
  );

  /// Perigo sólido: fundo red, texto branco.
  static final ButtonStyle danger = _solido(
    fundo: AppColors.red,
    pressionado: AppColors.redHover,
    texto: Colors.white,
  );

  /// Contorno: borda cyan 70%, texto cyan.
  static final ButtonStyle outline = _contorno(
    cor: AppColors.cyan,
    alphaBorda: 0.7,
  );

  /// Perigo com contorno: borda red 60%, texto red.
  static final ButtonStyle dangerOutline = _contorno(
    cor: AppColors.red,
    alphaBorda: 0.6,
  );

  /// Ghost (TextButton): texto muted; pressionado, fundo branco 5% e texto
  /// na cor principal.
  static final ButtonStyle ghost = ButtonStyle(
    padding: const WidgetStatePropertyAll(_padding),
    minimumSize: const WidgetStatePropertyAll(Size(48, 40)),
    shape: const WidgetStatePropertyAll(StadiumBorder()),
    textStyle: WidgetStatePropertyAll(_texto(14)),
    foregroundColor: WidgetStateProperty.resolveWith((s) {
      if (s.contains(WidgetState.disabled)) {
        return AppColors.muted.withValues(alpha: 0.5);
      }
      return s.contains(WidgetState.pressed) ? AppColors.text : AppColors.muted;
    }),
    backgroundColor: WidgetStateProperty.resolveWith(
      (s) => s.contains(WidgetState.pressed)
          ? Colors.white.withValues(alpha: 0.05)
          : Colors.transparent,
    ),
    overlayColor: const WidgetStatePropertyAll(Colors.transparent),
    splashFactory: NoSplash.splashFactory,
  );

  /// Versão pequena de qualquer estilo: padding 14×6, texto 12.
  static ButtonStyle small(ButtonStyle base) => base.copyWith(
    padding: const WidgetStatePropertyAll(_paddingSmall),
    minimumSize: const WidgetStatePropertyAll(Size(40, 32)),
    textStyle: WidgetStatePropertyAll(_texto(12)),
  );
}
