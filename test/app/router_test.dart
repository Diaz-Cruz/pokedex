import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/app/router.dart';
import 'package:pokedex/core/storage/key_value_store.dart';
import 'package:pokedex/features/catalog/domain/pokemon.dart';
import 'package:pokedex/features/catalog/domain/pokemon_detail.dart';
import 'package:pokedex/features/catalog/domain/pokemon_detail_repository.dart';
import 'package:pokedex/features/catalog/presentation/providers/catalog_providers.dart';
import 'package:pokedex/features/catalog/presentation/providers/detail_providers.dart';
import 'package:pokedex/features/favorites/domain/favorites_repository.dart';
import 'package:pokedex/features/favorites/presentation/providers/favorites_providers.dart';

import '../helpers/in_memory_store.dart';

const pikachu = Pokemon(id: 25, name: 'pikachu', types: ['electric']);

// Sin imagen ni evoluciones: la navegación se prueba sin red ni base.
const pikachuDetail = PokemonDetail(
  id: 25,
  speciesId: 25,
  name: 'pikachu',
  types: ['electric'],
  imageUrl: null,
  shinyImageUrl: null,
  heightDm: 4,
  weightHg: 60,
  stats: [PokemonStat('hp', 35)],
  abilities: [],
  eggGroups: [],
  games: [],
  evolution: [],
  forms: [],
  matchups: {},
  lastSyncedAt: null,
);

class FakeDetailRepository implements PokemonDetailRepository {
  final refreshed = <int>[];

  @override
  Stream<PokemonDetail?> watchDetail(int id) => Stream.value(pikachuDetail);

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
  Future<void> refreshDetail(int id, {bool force = false}) async =>
      refreshed.add(id);
}

class FakeFavoritesRepository implements FavoritesRepository {
  @override
  Stream<bool> watchIsFavorite(int pokemonId) => Stream.value(false);

  @override
  Stream<List<Pokemon>> watchFavorites() => Stream.value(const []);

  @override
  Stream<Set<int>> watchFavoriteIds() => Stream.value(const {});

  @override
  Future<void> toggle(int pokemonId) async {}
}

late ProviderContainer container;
late FakeDetailRepository details;

Future<void> pumpApp(WidgetTester tester) async {
  details = FakeDetailRepository();
  container = ProviderContainer(
    overrides: [
      catalogViewStateProvider.overrideWithValue(
        const CatalogData([pikachu], isSyncing: false),
      ),
      pokemonDetailRepositoryProvider.overrideWithValue(details),
      favoritesRepositoryProvider.overrideWithValue(FakeFavoritesRepository()),
      keyValueStoreProvider.overrideWithValue(InMemoryStore()),
      catalogTypesProvider.overrideWith((ref) => Stream.value(const [])),
      catalogGenerationsProvider.overrideWith((ref) => Stream.value(const [])),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(routerConfig: container.read(routerProvider)),
    ),
  );
}

void main() {
  group('navegación según el ancho', shellTests);

  testWidgets('tocar una fila abre el detalle y Atrás vuelve', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.text('Pikachu'));
    await tester.pumpAndSettle();
    expect(find.text('Estadísticas'), findsOneWidget);
    expect(find.byTooltip('Agregar a favoritos'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Estadísticas'), findsNothing);
    expect(find.text('Pikachu'), findsOneWidget);
  });

  testWidgets('cambiar de pestaña conserva la pila de cada rama', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.text('Pikachu'));
    await tester.pumpAndSettle();

    // El corazón del detalle usa el mismo icono que la pestaña: se busca
    // por texto, que aún es único porque Favoritos no se ha construido.
    await tester.tap(find.text('Favoritos'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Aún no tienes favoritos'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.list_alt_outlined));
    await tester.pumpAndSettle();
    expect(find.text('Estadísticas'), findsOneWidget);
  });

  testWidgets('una dirección mal formada no rompe la app', (tester) async {
    await pumpApp(tester);

    container.read(routerProvider).go('/catalog/pokemon/abc');
    await tester.pumpAndSettle();

    expect(find.text('Esta pantalla no existe.'), findsOneWidget);
  });

  testWidgets('cambiar de forma pide el detalle del id nuevo', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('Pikachu'));
    await tester.pumpAndSettle();
    expect(details.refreshed, [25]);

    unawaited(
      container.read(routerProvider).replace<void>('/catalog/pokemon/10080'),
    );
    await tester.pumpAndSettle();
    expect(details.refreshed, [25, 10080]);

    // Se reemplazó el detalle: Atrás vuelve al catálogo, no a la otra forma.
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Estadísticas'), findsNothing);
  });
}

// La barra inferior pasa a riel cuando la ventana es ancha.
void shellTests() {
  Future<void> pumpAt(WidgetTester tester, double width) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = Size(width, 800);
    addTearDown(tester.view.reset);
    await pumpApp(tester);
    await tester.pump();
  }

  testWidgets('compacto: barra inferior', (tester) async {
    await pumpAt(tester, 400);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);
  });

  testWidgets('mediano: riel con las etiquetas debajo', (tester) async {
    await pumpAt(tester, 700);
    expect(find.byType(NavigationBar), findsNothing);
    expect(
      tester.widget<NavigationRail>(find.byType(NavigationRail)).extended,
      isFalse,
    );
  });

  testWidgets('expandido: riel con las etiquetas al lado, y navega', (
    tester,
  ) async {
    await pumpAt(tester, 1000);
    expect(
      tester.widget<NavigationRail>(find.byType(NavigationRail)).extended,
      isTrue,
    );

    await tester.tap(find.text('Ajustes'));
    await tester.pumpAndSettle();
    expect(find.text('Simular API caída'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
