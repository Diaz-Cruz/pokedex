import 'catalog_sync_info.dart';
import 'pokemon.dart';

abstract interface class PokemonRepository {
  Stream<List<Pokemon>> watchCatalog();

  Stream<CatalogSyncInfo> watchSyncInfo();

  Future<void> refresh({bool force = false});

  Future<void> recoverInterruptedSync();
}
