import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/core/ui/app_theme.dart';
import 'package:pokedex/features/catalog/domain/pokemon.dart';
import 'package:pokedex/features/catalog/domain/pokemon_detail.dart';
import 'package:pokedex/features/catalog/domain/pokemon_detail_repository.dart';
import 'package:pokedex/features/catalog/presentation/providers/detail_providers.dart';
import 'package:pokedex/features/catalog/presentation/screens/pokemon_detail_screen.dart';
import 'package:pokedex/features/favorites/domain/favorites_repository.dart';
import 'package:pokedex/features/favorites/presentation/providers/favorites_providers.dart';

// Sin imágenes: se dibuja el respaldo y no hace falta disco ni red.
const charizard = PokemonDetail(
  id: 6,
  speciesId: 6,
  name: 'charizard',
  types: ['fire', 'flying'],
  imageUrl: null,
  shinyImageUrl: null,
  heightDm: 17,
  weightHg: 905,
  stats: [
    PokemonStat('hp', 78),
    PokemonStat('attack', 84),
    PokemonStat('defense', 78),
    PokemonStat('special-attack', 109),
    PokemonStat('special-defense', 85),
    PokemonStat('speed', 100),
  ],
  abilities: [
    PokemonAbility(name: 'blaze', isHidden: false, effect: 'Powers up fire.'),
    PokemonAbility(name: 'solar-power', isHidden: true),
  ],
  eggGroups: ['monster', 'dragon'],
  games: ['red', 'blue'],
  evolution: [
    EvolutionStep(speciesId: 4, name: 'charmander'),
    EvolutionStep(
      speciesId: 5,
      name: 'charmeleon',
      evolvesFromSpeciesId: 4,
      trigger: 'level-up',
      minLevel: 16,
    ),
    EvolutionStep(
      speciesId: 6,
      name: 'charizard',
      evolvesFromSpeciesId: 5,
      trigger: 'level-up',
      minLevel: 36,
    ),
  ],
  forms: [
    PokemonForm(id: 6, name: 'charizard', isDefault: true),
    PokemonForm(id: 10034, name: 'charizard-mega-x', isDefault: false),
  ],
  matchups: {'rock': 4, 'water': 2, 'electric': 2, 'grass': 0.25, 'ground': 0},
  lastSyncedAt: null,
);

class _Details implements PokemonDetailRepository {
  @override
  Stream<PokemonDetail?> watchDetail(int id) => Stream.value(charizard);

  @override
  Stream<List<PokemonMove>> watchMoves(
    int id, {
    required String versionGroup,
    required String method,
    required bool orderByLevel,
  }) => Stream.value(const []);

  @override
  Stream<List<String>> watchVersionGroups(int id) => Stream.value(const []);

  @override
  Future<void> refreshDetail(int id, {bool force = false}) async {}
}

class _Favorites implements FavoritesRepository {
  @override
  Stream<bool> watchIsFavorite(int pokemonId) => Stream.value(true);

  @override
  Stream<List<Pokemon>> watchFavorites() => Stream.value(const []);

  @override
  Stream<Set<int>> watchFavoriteIds() => Stream.value(const {6});

  @override
  Future<void> toggle(int pokemonId) async {}
}

Widget harness({
  double textScale = 1,
  Brightness brightness = Brightness.light,
}) => ProviderScope(
  overrides: [
    pokemonDetailRepositoryProvider.overrideWithValue(_Details()),
    favoritesRepositoryProvider.overrideWithValue(_Favorites()),
  ],
  child: MaterialApp(
    theme: buildTheme(brightness),
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(
        context,
      ).copyWith(textScaler: TextScaler.linear(textScale)),
      child: child!,
    ),
    home: const PokemonDetailScreen(pokemonId: 6),
  ),
);

// Pantalla alta: todas las secciones quedan construidas y se revisan a la vez.
void useTallScreen(WidgetTester tester, {double width = 420}) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, 3200);
  addTearDown(tester.view.reset);
}

void main() {
  // Las miniaturas de la cadena evolutiva pasan por la caché en disco, que
  // en las pruebas no existe: se le da una carpeta temporal y, al no haber
  // red, cada imagen cae en su respaldo.
  setUpAll(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (call) async => Directory.systemTemp.createTempSync('a11y').path,
        );
  });

  for (final brightness in Brightness.values) {
    testWidgets('detalle (${brightness.name}): táctiles, etiquetas y '
        'contraste', (tester) async {
      useTallScreen(tester);
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(harness(brightness: brightness));
      await tester.pumpAndSettle();
      expect(find.text('Debilidades y resistencias'), findsOneWidget);

      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      semantics.dispose();
    });
  }

  testWidgets('detalle con el texto al 200 %: nada se desborda', (
    tester,
  ) async {
    useTallScreen(tester, width: 360);
    await tester.pumpWidget(harness(textScale: 2));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Estadísticas'), findsOneWidget);
  });

  testWidgets('el detalle toma el color del tipo, también en oscuro', (
    tester,
  ) async {
    for (final brightness in Brightness.values) {
      await tester.pumpWidget(harness(brightness: brightness));
      await tester.pumpAndSettle();

      final theme = Theme.of(tester.element(find.text('Estadísticas')));
      expect(theme.brightness, brightness);
      expect(
        theme.colorScheme.primary,
        isNot(buildTheme(brightness).colorScheme.primary),
      );
      expect(
        theme.colorScheme.primary,
        buildTheme(
          brightness,
          seed: const Color(0xFFEE8130),
        ).colorScheme.primary,
      );
    }
  });

  testWidgets('en pantalla expandida las secciones van en dos columnas', (
    tester,
  ) async {
    useTallScreen(tester, width: 1000);
    await tester.pumpWidget(harness());
    await tester.pumpAndSettle();

    final stats = tester.getTopLeft(find.text('Estadísticas'));
    final evolution = tester.getTopLeft(find.text('Evoluciones'));
    expect(evolution.dx, greaterThan(stats.dx + 400));
    expect(tester.takeException(), isNull);

    // En un teléfono, una debajo de otra.
    tester.view.physicalSize = const Size(420, 3200);
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(find.text('Evoluciones')).dx,
      tester.getTopLeft(find.text('Estadísticas')).dx,
    );
  });
}
