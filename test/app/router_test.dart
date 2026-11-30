import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/app/router.dart';
import 'package:pokedex/features/catalog/domain/pokemon.dart';
import 'package:pokedex/features/catalog/domain/pokemon_detail.dart';
import 'package:pokedex/features/catalog/domain/pokemon_detail_repository.dart';
import 'package:pokedex/features/catalog/presentation/providers/catalog_providers.dart';
import 'package:pokedex/features/catalog/presentation/providers/detail_providers.dart';

const pikachu = Pokemon(id: 25, name: 'pikachu', types: ['electric']);
const detailText = 'Descargando el detalle…';

// El detalle nunca llega: la navegación se prueba sin red ni base.
class PendingDetailRepository implements PokemonDetailRepository {
  @override
  Stream<PokemonDetail?> watchDetail(int id) => Stream.value(null);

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

late ProviderContainer container;

Future<void> pumpApp(WidgetTester tester) async {
  container = ProviderContainer(
    overrides: [
      catalogViewStateProvider.overrideWithValue(
        const CatalogData([pikachu], isSyncing: false),
      ),
      pokemonDetailRepositoryProvider.overrideWithValue(
        PendingDetailRepository(),
      ),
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
  testWidgets('tocar una fila abre el detalle y Atrás vuelve', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.text('Pikachu'));
    await tester.pumpAndSettle();
    expect(find.text(detailText), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Pikachu'), findsOneWidget);
  });

  testWidgets('cambiar de pestaña conserva la pila de cada rama', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.text('Pikachu'));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.favorite_outline));
    await tester.pumpAndSettle();
    expect(find.textContaining('Aún no tienes favoritos'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.list_alt_outlined));
    await tester.pumpAndSettle();
    expect(find.text(detailText), findsOneWidget);
  });

  testWidgets('una dirección mal formada no rompe la app', (tester) async {
    await pumpApp(tester);

    container.read(routerProvider).go('/catalog/pokemon/abc');
    await tester.pumpAndSettle();

    expect(find.text('Esta pantalla no existe.'), findsOneWidget);
  });
}
