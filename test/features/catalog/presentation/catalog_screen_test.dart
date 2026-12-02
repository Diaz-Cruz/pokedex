import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/core/error/failure.dart';
import 'package:pokedex/core/storage/key_value_store.dart';
import 'package:pokedex/core/ui/pokeball.dart';
import 'package:pokedex/features/catalog/domain/pokemon.dart';
import 'package:pokedex/features/catalog/presentation/providers/catalog_providers.dart';
import 'package:pokedex/features/catalog/presentation/screens/catalog_screen.dart';
import 'package:pokedex/features/catalog/presentation/widgets/catalog_skeleton.dart';
import 'package:pokedex/features/catalog/presentation/widgets/pokemon_image.dart';
import 'package:pokedex/features/favorites/presentation/providers/favorites_providers.dart';

import '../../../helpers/in_memory_store.dart';

class FakeRefreshController extends CatalogRefreshController {
  int calls = 0;

  @override
  Future<void> refresh({bool force = false}) async => calls++;
}

Widget harness(CatalogViewState state, FakeRefreshController refresh) {
  return ProviderScope(
    overrides: [
      catalogViewStateProvider.overrideWithValue(state),
      catalogRefreshProvider.overrideWith(() => refresh),
      // Lo que necesita la barra de búsqueda y filtros, sin base ni disco.
      keyValueStoreProvider.overrideWithValue(InMemoryStore()),
      catalogTypesProvider.overrideWith((ref) => Stream.value(const ['fire'])),
      catalogGenerationsProvider.overrideWith((ref) => Stream.value(const [1])),
      favoriteIdsProvider.overrideWith((ref) => Stream.value(const {25})),
    ],
    child: const MaterialApp(home: CatalogScreen()),
  );
}

const pikachu = Pokemon(id: 25, name: 'pikachu', types: ['electric']);

void main() {
  testWidgets('datos: número, nombre, tipo y respaldo de imagen', (
    tester,
  ) async {
    await tester.pumpWidget(
      harness(
        const CatalogData([pikachu], isSyncing: false),
        FakeRefreshController(),
      ),
    );

    expect(find.text('#025'), findsOneWidget);
    expect(find.text('Pikachu'), findsOneWidget);
    expect(find.text('Electric'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(PokemonImage),
        matching: find.byType(Pokeball),
      ),
      findsOneWidget,
    );
  });

  testWidgets('cargando: esqueleto con la forma del catálogo', (tester) async {
    await tester.pumpWidget(
      harness(const CatalogLoading(), FakeRefreshController()),
    );

    expect(find.byType(CatalogSkeleton), findsOneWidget);
  });

  testWidgets('error de red: mensaje y Reintentar fuerza un refresh', (
    tester,
  ) async {
    final refresh = FakeRefreshController();
    await tester.pumpWidget(
      harness(const CatalogError(NetworkFailure()), refresh),
    );

    expect(find.textContaining('no hay conexión'), findsOneWidget);
    await tester.tap(find.text('Reintentar'));
    expect(refresh.calls, 1);
  });

  testWidgets('vacío: mensaje y Reintentar', (tester) async {
    await tester.pumpWidget(
      harness(const CatalogEmpty(), FakeRefreshController()),
    );

    expect(find.text('PokeAPI no devolvió ningún Pokémon.'), findsOneWidget);
    expect(find.text('Reintentar'), findsOneWidget);
  });

  testWidgets('sin resultados: mensaje propio y Limpiar filtros', (
    tester,
  ) async {
    await tester.pumpWidget(
      harness(const CatalogNoResults(), FakeRefreshController()),
    );
    await tester.pump();

    expect(find.textContaining('Ningún Pokémon guardado'), findsOneWidget);
    expect(find.text('Limpiar filtros'), findsOneWidget);
    // No es el estado vacío del catálogo.
    expect(find.text('Reintentar'), findsNothing);
  });

  testWidgets('catálogo parcial: aviso con los dos números', (tester) async {
    await tester.pumpWidget(
      harness(
        const CatalogData(
          [pikachu],
          isSyncing: false,
          partial: (local: 400, remote: 1025),
        ),
        FakeRefreshController(),
      ),
    );

    expect(
      find.text('Catálogo incompleto: 400 de 1025 Pokémon guardados.'),
      findsOneWidget,
    );
  });

  testWidgets('un favorito lleva corazón y se anuncia como favorito', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      harness(
        const CatalogData([pikachu], isSyncing: false),
        FakeRefreshController(),
      ),
    );
    await tester.pump();

    expect(find.byIcon(Icons.favorite), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Pikachu.*favorito')), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('elegir un tipo: el chip dice el valor y aparece Limpiar', (
    tester,
  ) async {
    await tester.pumpWidget(
      harness(
        const CatalogData([pikachu], isSyncing: false),
        FakeRefreshController(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Limpiar'), findsNothing);

    await tester.tap(find.text('Tipo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Fire'));
    await tester.pumpAndSettle();

    expect(find.text('Tipo'), findsNothing);
    expect(find.text('Fire'), findsOneWidget);
    expect(find.text('Limpiar'), findsOneWidget);
  });
}
