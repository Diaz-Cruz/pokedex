import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/core/storage/key_value_store.dart';
import 'package:pokedex/features/catalog/domain/catalog_query.dart';
import 'package:pokedex/features/catalog/presentation/providers/catalog_query_controller.dart';

import '../../../helpers/in_memory_store.dart';

void main() {
  testWidgets('la búsqueda espera 400 ms sin teclear y se guarda', (
    tester,
  ) async {
    final store = InMemoryStore();
    final container = ProviderContainer.test(
      overrides: [keyValueStoreProvider.overrideWithValue(store)],
    );
    final notifier = container.read(catalogQueryProvider.notifier);
    await container.read(catalogQueryProvider.future);

    notifier.onSearchChanged('pi');
    await tester.pump(const Duration(milliseconds: 200));
    notifier.onSearchChanged('pika');
    await tester.pump(const Duration(milliseconds: 399));
    expect(container.read(catalogQueryProvider).value!.search, '');

    await tester.pump(const Duration(milliseconds: 2));
    expect(container.read(catalogQueryProvider).value!.search, 'pika');
    expect(store.values['catalog_query'], contains('pika'));
  });

  testWidgets('al arrancar se restaura la consulta guardada', (tester) async {
    final container = ProviderContainer.test(
      overrides: [
        keyValueStoreProvider.overrideWithValue(
          InMemoryStore({
            'catalog_query':
                '{"search":"","type":"fire","generation":1,"sort":"name"}',
          }),
        ),
      ],
    );

    final query = await container.read(catalogQueryProvider.future);

    expect(
      query,
      const CatalogQuery(type: 'fire', generation: 1, sort: CatalogSort.name),
    );
  });

  testWidgets('una preferencia corrupta no rompe el arranque', (tester) async {
    final container = ProviderContainer.test(
      overrides: [
        keyValueStoreProvider.overrideWithValue(
          InMemoryStore({'catalog_query': 'esto no es JSON'}),
        ),
      ],
    );

    expect(
      await container.read(catalogQueryProvider.future),
      const CatalogQuery(),
    );
  });

  testWidgets('limpiar cancela una búsqueda pendiente y conserva el orden', (
    tester,
  ) async {
    final container = ProviderContainer.test(
      overrides: [keyValueStoreProvider.overrideWithValue(InMemoryStore())],
    );
    final notifier = container.read(catalogQueryProvider.notifier);
    await container.read(catalogQueryProvider.future);

    notifier
      ..setType('fire')
      ..setSort(CatalogSort.name)
      ..onSearchChanged('char')
      ..clear();
    await tester.pump(const Duration(milliseconds: 500));

    expect(
      container.read(catalogQueryProvider).value,
      const CatalogQuery(sort: CatalogSort.name),
    );
  });

  testWidgets('elegir el filtro que ya estaba no escribe de nuevo', (
    tester,
  ) async {
    final store = InMemoryStore();
    final container = ProviderContainer.test(
      overrides: [keyValueStoreProvider.overrideWithValue(store)],
    );
    final notifier = container.read(catalogQueryProvider.notifier);
    await container.read(catalogQueryProvider.future);

    notifier.setType('fire');
    await tester.pump();
    store.values.clear();
    notifier.setType('fire');
    await tester.pump();

    expect(store.values, isEmpty);
  });
}
