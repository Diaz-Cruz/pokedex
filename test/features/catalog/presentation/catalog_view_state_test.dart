import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/core/sync/sync_status.dart';
import 'package:pokedex/features/catalog/domain/catalog_sync_info.dart';
import 'package:pokedex/features/catalog/domain/pokemon.dart';
import 'package:pokedex/features/catalog/domain/pokemon_repository.dart';
import 'package:pokedex/features/catalog/presentation/providers/catalog_providers.dart';

class FakeRepository implements PokemonRepository {
  FakeRepository({this.items = const [], this.status = SyncStatus.idle});

  final List<Pokemon> items;
  final SyncStatus status;

  @override
  Stream<List<Pokemon>> watchCatalog() => Stream.value(items);

  @override
  Stream<CatalogSyncInfo> watchSyncInfo() =>
      Stream.value(CatalogSyncInfo(status: status));

  @override
  Future<void> refresh({bool force = false}) async {}

  @override
  Future<void> recoverInterruptedSync() async {}
}

const pikachu = Pokemon(id: 25, name: 'pikachu', types: ['electric']);

Future<CatalogViewState> stateFor(FakeRepository repo) async {
  final container = ProviderContainer.test(
    overrides: [pokemonRepositoryProvider.overrideWithValue(repo)],
  );
  container.listen(catalogViewStateProvider, (_, _) {});
  await container.read(catalogProvider.future);
  await container.read(catalogSyncInfoProvider.future);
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
}
