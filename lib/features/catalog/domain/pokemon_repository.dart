import 'catalog_query.dart';
import 'catalog_sync_info.dart';
import 'pokemon.dart';

abstract interface class PokemonRepository {
  Stream<List<Pokemon>> watchCatalog(CatalogQuery query);

  // Opciones de los filtros: solo lo que existe en la base.
  Stream<List<String>> watchTypes();
  Stream<List<int>> watchGenerations();

  // Cuántos Pokémon hay guardados, sin filtros.
  Stream<int> watchLocalCount();

  Stream<CatalogSyncInfo> watchSyncInfo();

  Future<void> refresh({bool force = false});

  Future<void> recoverInterruptedSync();

  // Compara lo guardado con lo último verificado de PokeAPI y restaura lo
  // alterado. Devuelve cuántos recursos se restauraron. Lanza un Failure.
  Future<int> verifyIntegrity();
}
