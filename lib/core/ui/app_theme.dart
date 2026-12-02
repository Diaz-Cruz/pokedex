import 'package:flutter/material.dart';

import 'contrast.dart';

const brandSeed = Color(0xFFE3350D);

// Fuente incluida en la app (assets/fonts): no se descarga, así que tampoco
// falla sin conexión. Los estilos que se escriben enteros a mano tienen que
// nombrarla; los demás la heredan del tema.
const _font = 'Outfit';

// Grises de fondo y de texto. Son fijos: no se derivan del color de acento,
// porque una paleta generada desde un rojo tiñe de rosa todas las superficies.
class _Neutrals {
  const _Neutrals({
    required this.background,
    required this.card,
    required this.container,
    required this.containerHigh,
    required this.text,
    required this.textMuted,
    required this.outline,
    required this.line,
  });

  final Color background;
  final Color card;
  final Color container;
  final Color containerHigh;
  final Color text;
  final Color textMuted;
  final Color outline;
  final Color line;

  static const light = _Neutrals(
    background: Color(0xFFF5F6F8),
    card: Color(0xFFFFFFFF),
    container: Color(0xFFEEF0F3),
    containerHigh: Color(0xFFE6E8EC),
    text: Color(0xFF14171C),
    textMuted: Color(0xFF545B66),
    outline: Color(0xFF7A828E),
    line: Color(0xFFD9DDE3),
  );

  static const dark = _Neutrals(
    background: Color(0xFF0E1014),
    card: Color(0xFF171A20),
    container: Color(0xFF1F232B),
    containerHigh: Color(0xFF272C35),
    text: Color(0xFFECEEF2),
    textMuted: Color(0xFFA9B0BC),
    outline: Color(0xFF7D8590),
    line: Color(0xFF2F353F),
  );
}

// Un solo tema para claro y oscuro. La semilla es el color de acento: el
// rojo de la marca en la app y el color del tipo en el detalle de un Pokémon.
ThemeData buildTheme(Brightness brightness, {Color seed = brandSeed}) {
  final n = brightness == Brightness.light ? _Neutrals.light : _Neutrals.dark;

  // El acento se usa como texto y como relleno. Se ajusta contra la
  // superficie más desfavorable para que se lea sobre todas.
  final primary = contrastingWith(seed, n.containerHigh);
  // La barra superior lleva el color de acento. Si el blanco casi se lee
  // sobre él (3:1), se oscurece un poco y la letra va en blanco. Si es un
  // color claro (fuego, eléctrico), oscurecerlo lo dejaría marrón: se
  // conserva vivo y la letra va en negro.
  final whiteFits = contrastRatio(Colors.white, seed) >= 3;
  final bar = whiteFits ? darkenForWhiteText(seed) : seed;
  final barInk = whiteFits ? Colors.white : Colors.black;

  final scheme = ColorScheme.fromSeed(seedColor: seed, brightness: brightness)
      .copyWith(
        primary: primary,
        onPrimary: readableOn(primary),
        primaryContainer: n.containerHigh,
        onPrimaryContainer: n.text,
        secondary: n.textMuted,
        onSecondary: n.background,
        secondaryContainer: n.containerHigh,
        onSecondaryContainer: n.text,
        surface: n.background,
        onSurface: n.text,
        onSurfaceVariant: n.textMuted,
        surfaceContainerLowest: n.card,
        surfaceContainerLow: n.card,
        surfaceContainer: n.container,
        surfaceContainerHigh: n.container,
        surfaceContainerHighest: n.containerHigh,
        surfaceTint: Colors.transparent,
        outline: n.outline,
        outlineVariant: n.line,
        inverseSurface: n.text,
        onInverseSurface: n.background,
        inversePrimary: contrastingWith(seed, n.text),
      );

  final rounded = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(14),
  );

  return ThemeData(
    colorScheme: scheme,
    fontFamily: _font,
    scaffoldBackgroundColor: n.background,
    textTheme: const TextTheme(
      headlineSmall: TextStyle(fontWeight: FontWeight.w800),
      titleLarge: TextStyle(fontWeight: FontWeight.w700),
      titleMedium: TextStyle(fontWeight: FontWeight.w700),
      titleSmall: TextStyle(fontWeight: FontWeight.w700),
      labelLarge: TextStyle(fontWeight: FontWeight.w600),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: bar,
      foregroundColor: barInk,
      centerTitle: false,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleTextStyle: TextStyle(
        fontFamily: _font,
        color: barInk,
        fontSize: 24,
        fontWeight: FontWeight.w800,
        letterSpacing: 0.2,
      ),
    ),
    // Tarjetas planas con borde fino: en modo oscuro las sombras no se ven.
    cardTheme: CardThemeData(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: n.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: n.line),
      ),
    ),
    // El chip elegido se invierte (fondo del color del texto): se distingue
    // sin depender de un tono.
    chipTheme: ChipThemeData(
      shape: const StadiumBorder(),
      side: BorderSide(color: n.line),
      backgroundColor: n.card,
      selectedColor: n.text,
      checkmarkColor: n.background,
      iconTheme: IconThemeData(color: n.textMuted, size: 18),
      labelStyle: TextStyle(
        fontFamily: _font,
        fontWeight: FontWeight.w600,
        color: WidgetStateColor.resolveWith(
          (states) =>
              states.contains(WidgetState.selected) ? n.background : n.text,
        ),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 52),
        shape: rounded,
        textStyle: const TextStyle(
          fontFamily: _font,
          fontSize: 16,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, 52),
        shape: rounded,
        side: BorderSide(color: n.line),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: n.card,
      indicatorColor: n.containerHigh,
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          color: states.contains(WidgetState.selected) ? primary : n.textMuted,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return TextStyle(
          fontFamily: _font,
          fontSize: 12,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          color: selected ? n.text : n.textMuted,
        );
      }),
    ),
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: n.card,
      indicatorColor: n.containerHigh,
      selectedIconTheme: IconThemeData(color: primary),
      unselectedIconTheme: IconThemeData(color: n.textMuted),
      selectedLabelTextStyle: TextStyle(
        fontFamily: _font,
        fontWeight: FontWeight.w700,
        color: n.text,
      ),
      unselectedLabelTextStyle: TextStyle(
        fontFamily: _font,
        fontWeight: FontWeight.w500,
        color: n.textMuted,
      ),
    ),
    dividerTheme: DividerThemeData(color: n.line, space: 1, thickness: 1),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: primary,
      linearTrackColor: n.containerHigh,
    ),
    // Flotante: el aviso no tapa la barra de pestañas.
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
  );
}
