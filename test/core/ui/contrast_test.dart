import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/core/ui/app_theme.dart';
import 'package:pokedex/core/ui/contrast.dart';
import 'package:pokedex/features/catalog/presentation/format/type_colors.dart';

void main() {
  test('la razón de contraste va de 1 a 21', () {
    expect(contrastRatio(Colors.white, Colors.white), 1);
    expect(contrastRatio(Colors.white, Colors.black), closeTo(21, 0.01));
  });

  test('cada color de tipo tiene texto con contraste de 4,5:1 o más', () {
    expect(typeColors, hasLength(18));
    for (final entry in typeColors.entries) {
      final ratio = contrastRatio(readableOn(entry.value), entry.value);
      expect(ratio, greaterThanOrEqualTo(4.5), reason: entry.key);
    }
  });

  test('blanco o negro nunca baja de 4,5:1, sea cual sea el fondo', () {
    for (var v = 0; v <= 255; v++) {
      final gray = Color.fromARGB(255, v, v, v);
      expect(
        contrastRatio(readableOn(gray), gray),
        greaterThanOrEqualTo(4.5),
        reason: 'gris $v',
      );
    }
  });

  test('el color oscurecido admite texto blanco', () {
    for (final entry in {...typeColors, 'marca': brandSeed}.entries) {
      expect(
        contrastRatio(Colors.white, darkenForWhiteText(entry.value)),
        greaterThanOrEqualTo(4.5),
        reason: entry.key,
      );
    }
  });

  test('un color que ya cumple no se oscurece', () {
    const dark = Color(0xFF705746);
    expect(darkenForWhiteText(dark), dark);
  });

  group('tema', () {
    // Grises fijos, como mucho algo fríos: el rojo nunca domina. Una paleta
    // generada desde el rojo de la marca daba fondos rosados.
    bool isNeutral(Color c) =>
        c.r <= c.g + 0.01 && c.r <= c.b + 0.01 && c.b - c.r < 0.08;

    for (final brightness in Brightness.values) {
      test('${brightness.name}: superficies neutras, sea cual sea el '
          'acento', () {
        for (final seed in [brandSeed, ...typeColors.values]) {
          final s = buildTheme(brightness, seed: seed).colorScheme;
          for (final surface in [
            s.surface,
            s.surfaceContainerLowest,
            s.surfaceContainer,
            s.surfaceContainerHighest,
            s.primaryContainer,
            s.secondaryContainer,
          ]) {
            expect(isNeutral(surface), isTrue, reason: '$seed → $surface');
          }
        }
      });

      test('${brightness.name}: el acento se lee como texto y como '
          'relleno', () {
        for (final entry in {...typeColors, 'marca': brandSeed}.entries) {
          final theme = buildTheme(brightness, seed: entry.value);
          final s = theme.colorScheme;
          for (final surface in [
            s.surface,
            s.surfaceContainerLowest,
            s.surfaceContainerHighest,
          ]) {
            expect(
              contrastRatio(s.primary, surface),
              greaterThanOrEqualTo(4.5),
              reason: entry.key,
            );
          }
          expect(
            contrastRatio(s.onPrimary, s.primary),
            greaterThanOrEqualTo(4.5),
            reason: entry.key,
          );
          expect(
            contrastRatio(
              theme.appBarTheme.foregroundColor!,
              theme.appBarTheme.backgroundColor!,
            ),
            greaterThanOrEqualTo(4.5),
            reason: entry.key,
          );
          expect(
            contrastRatio(s.onSurfaceVariant, s.surfaceContainerHighest),
            greaterThanOrEqualTo(4.5),
            reason: entry.key,
          );
        }
      });
    }
  });
}
