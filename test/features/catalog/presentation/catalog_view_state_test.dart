import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/core/storage/key_value_store.dart';
import 'package:pokedex/core/sync/sync_status.dart';
import 'package:pokedex/features/catalog/domain/catalog_query.dart';
import 'package:pokedex/features/catalog/domain/catalog_sync_info.dart';
import 'package:pokedex/features/catalog/domain/pokemon.dart';
import 'package:pokedex/features/catalog/domain/pokemon_repository.dart';
import 'package:pokedex/features/catalog/presentation/providers/catalog_providers.dart';
import 'package:pokedex/features/catalog/presentation/providers/catalog_query_controller.dart';

import '../../../helpers/in_memory_store.dart';

class FakeRepository implements PokemonRepository {
  FakeRepository({
    this.items = const [],
    this.status = SyncStatus.idle,
    int? localCount,
    this.remoteTotal,
  }) : localCount = localCount ?? items.length;

  final List<Pokemon> items;
  final SyncStatus status;
  final int localCount;
  final int? remoteTotal;

  @override
  Stream<List<Pokemon>> watchCatalog(CatalogQuery query) => Stream.value(items);

  @override
  Stream<List<String>> watchTypes() => Stream.value(const []);

  @override
  Stream<List<int>> watchGenerations() => Stream.value(const []);

  @override
  Stream<int> watchLocalCount() => Stream.value(localCount);

  @override
  Stream<CatalogSyncInfo> watchSyncInfo() =>
      Stream.value(CatalogSyncInfo(status: status, remoteTotal: remoteTotal));

  @override
  Future<void> refresh({bool force = false}) async {}

  @override
  Future<void> recoverInterruptedSync() async {}

  @override
  Future<int> verifyIntegrity() async => 0;
}

const pikachu = Pokemon(id: 25, name: 'pikachu', types: ['electric']);

Future<CatalogViewState> stateFor(FakeRepository repo) async {
  final container = ProviderContainer.test(
    overrides: [
      pokemonRepositoryProvider.overrideWithValue(repo),
      keyValueStoreProvider.overrideWithValue(InMemoryStore()),
    ],
  );
  container.listen(catalogViewStateProvider, (_, _) {});
  await container.read(catalogQueryProvider.future);
  await container.read(catalogProvider.future);
  await container.read(catalogSyncInfoProvider.future);
  await container.read(localCatalogCountProvider.future);
  return container.read(catalogViewStateProvider);
}

void main() {
  test('con datos locales: CatalogData, aunque el sync haya fallado', () async {
    final state = await stateFor(
      FakeRepository(items: [pikachu], status: SyncStatus.failed),
    );
    expect(state, isA<CatalogData>());
  });

  test('sin datos y sincronizando: CatalogLoading', () async {
    final state = await stateFor(FakeRepository(status: SyncStatus.syncing));
    expect(state, isA<CatalogLoading>());
  });

  test('sin datos y sync completo: CatalogEmpty', () async {
    final state = await stateFor(FakeRepository(status: SyncStatus.completed));
    expect(state, isA<CatalogEmpty>());
  });

  test('sin datos y sync fallido: CatalogError', () async {
    final state = await stateFor(FakeRepository(status: SyncStatus.failed));
    expect(state, isA<CatalogError>());
  });

  test(
    'hay datos pero el filtro no encuentra nada: CatalogNoResults',
    () async {
      final state = await stateFor(
        FakeRepository(localCount: 5, status: SyncStatus.completed),
      );
      expect(state, isA<CatalogNoResults>());
    },
  );

  test(
    'menos locales que remotos: catálogo parcial con los dos números',
    () async {
      final state = await stateFor(
        FakeRepository(
          items: [pikachu],
          localCount: 300,
          remoteTotal: 1025,
          status: SyncStatus.failed,
        ),
      );

      final partial = (state as CatalogData).partial;
      expect(partial, isNotNull);
      expect(partial!.local, 300);
      expect(partial.remote, 1025);
    },
  );

  test('catálogo completo: sin aviso de parcial', () async {
    final state = await stateFor(
      FakeRepository(
        items: [pikachu],
        localCount: 1025,
        remoteTotal: 1025,
        status: SyncStatus.completed,
      ),
    );
    expect((state as CatalogData).partial, isNull);
  });

  test(
    'sin total remoto conocido: parcial hasta que un sync termine',
    () async {
      final failed = await stateFor(
        FakeRepository(items: [pikachu], status: SyncStatus.failed),
      );
      expect((failed as CatalogData).partial, isNotNull);

      final completed = await stateFor(
        FakeRepository(items: [pikachu], status: SyncStatus.completed),
      );
      expect((completed as CatalogData).partial, isNull);
    },
  );
}
