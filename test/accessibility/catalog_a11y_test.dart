import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/core/storage/key_value_store.dart';
import 'package:pokedex/core/ui/app_theme.dart';
import 'package:pokedex/features/catalog/domain/pokemon.dart';
import 'package:pokedex/features/catalog/presentation/providers/catalog_providers.dart';
import 'package:pokedex/features/catalog/presentation/screens/catalog_screen.dart';
import 'package:pokedex/features/catalog/presentation/widgets/catalog_skeleton.dart';
import 'package:pokedex/features/favorites/presentation/providers/favorites_providers.dart';

import '../helpers/in_memory_store.dart';

// Sin imageUrl: se dibuja el respaldo y la prueba no necesita disco ni red.
// Un tipo de fondo claro (texto negro) y otro oscuro (texto blanco).
const pikachu = Pokemon(id: 25, name: 'pikachu', types: ['electric']);
const charizard = Pokemon(id: 6, name: 'charizard', types: ['fire', 'flying']);
const gengar = Pokemon(id: 94, name: 'gengar', types: ['ghost', 'poison']);

Widget harness({
  double textScale = 1,
  TextScaler? textScaler,
  Brightness brightness = Brightness.light,
  CatalogViewState state = const CatalogData([
    pikachu,
    charizard,
    gengar,
  ], isSyncing: false),
}) => ProviderScope(
  overrides: [
    catalogViewStateProvider.overrideWithValue(state),
    keyValueStoreProvider.overrideWithValue(InMemoryStore()),
    favoriteIdsProvider.overrideWith((ref) => Stream.value(const {25})),
    catalogTypesProvider.overrideWith(
      (ref) => Stream.value(const ['electric', 'fire']),
    ),
    catalogGenerationsProvider.overrideWith((ref) => Stream.value(const [1])),
  ],
  child: MaterialApp(
    theme: buildTheme(brightness),
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(
        context,
      ).copyWith(textScaler: textScaler ?? TextScaler.linear(textScale)),
      child: child!,
    ),
    home: const CatalogScreen(),
  ),
);

void main() {
  for (final brightness in Brightness.values) {
    testWidgets('catálogo (${brightness.name}): táctiles, etiquetas y '
        'contraste', (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(harness(brightness: brightness));
      await tester.pump();

      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      semantics.dispose();
    });
  }

  testWidgets('catálogo con el texto al 200 %: nada se desborda', (
    tester,
  ) async {
    await tester.pumpWidget(harness(textScale: 2));
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.text('Pikachu'), findsOneWidget);
  });

  testWidgets('con el escalado no lineal de Android las tarjetas también '
      'crecen', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(411, 900);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(harness(textScaler: const _AndroidLikeScaler()));
    await tester.pump();

    expect(tester.takeException(), isNull);
  });

  testWidgets('en teléfono caben dos columnas; en pantalla ancha, más', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    double columns() {
      final first = tester.getTopLeft(find.text('Pikachu'));
      final second = tester.getTopLeft(find.text('Charizard'));
      final third = tester.getTopLeft(find.text('Gengar'));
      // Misma fila = misma altura.
      if (third.dy == first.dy) return 3;
      return second.dy == first.dy ? 2 : 1;
    }

    tester.view.physicalSize = const Size(400, 800);
    await tester.pumpWidget(harness());
    await tester.pump();
    expect(find.byType(SliverGrid), findsOneWidget);
    expect(columns(), 2);

    tester.view.physicalSize = const Size(1000, 800);
    await tester.pump();
    expect(columns(), 3);
    expect(tester.takeException(), isNull);
  });

  testWidgets('la carga es una sola frase para el lector de pantalla', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(harness(state: const CatalogLoading()));
    await tester.pump();

    expect(find.byType(CatalogSkeleton), findsOneWidget);
    expect(find.bySemanticsLabel('Cargando el catálogo'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('el esqueleto aguanta una ventana sin tamaño', (tester) async {
    tester.view.physicalSize = Size.zero;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(harness(state: const CatalogLoading()));

    expect(tester.takeException(), isNull);
  });

  testWidgets('con «quitar animaciones» el esqueleto queda quieto', (
    tester,
  ) async {
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: harness(state: const CatalogLoading()),
      ),
    );

    // Con una animación en marcha esto no terminaría nunca.
    await tester.pumpAndSettle();
    expect(find.byType(CatalogSkeleton), findsOneWidget);
  });

  testWidgets('el botón de borrar aparece al escribir y limpia el campo', (
    tester,
  ) async {
    await tester.pumpWidget(harness());
    await tester.pumpAndSettle();
    expect(find.byTooltip('Borrar búsqueda'), findsNothing);

    await tester.enterText(find.byType(TextField), 'pika');
    await tester.pump();
    expect(find.byTooltip('Borrar búsqueda'), findsOneWidget);

    await tester.tap(find.byTooltip('Borrar búsqueda'));
    await tester.pump();
    expect(find.text('pika'), findsNothing);
    expect(find.byTooltip('Borrar búsqueda'), findsNothing);
    // Deja pasar el retardo de la búsqueda.
    await tester.pump(const Duration(seconds: 1));
  });
}

// Como el escalado de Android desde la versión 14: la letra pequeña se
// duplica y la grande crece mucho menos.
class _AndroidLikeScaler extends TextScaler {
  const _AndroidLikeScaler();

  @override
  double scale(double fontSize) =>
      fontSize <= 20 ? fontSize * 2 : fontSize * 1.1;

  @override
  double get textScaleFactor => 2;
}
