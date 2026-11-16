import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/core/error/failure.dart';
import 'package:pokedex/features/catalog/domain/pokemon.dart';
import 'package:pokedex/features/catalog/presentation/providers/catalog_providers.dart';
import 'package:pokedex/features/catalog/presentation/screens/catalog_screen.dart';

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
    expect(find.byIcon(Icons.image_not_supported_outlined), findsOneWidget);
  });

  testWidgets('cargando: indicador de progreso', (tester) async {
    await tester.pumpWidget(
      harness(const CatalogLoading(), FakeRefreshController()),
    );

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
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
}
