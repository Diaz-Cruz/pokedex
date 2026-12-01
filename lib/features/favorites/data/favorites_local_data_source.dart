import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../../catalog/data/datasources/catalog_local_data_source.dart';

class FavoritesLocalDataSource {
  FavoritesLocalDataSource(this._db);

  final AppDatabase _db;

  Stream<bool> watchIsFavorite(int id) =>
      (_db.select(_db.favoriteTable)..where((f) => f.pokemonId.equals(id)))
          .watchSingleOrNull()
          .map((row) => row != null);

  // El más reciente primero; a igual fecha, por número.
  Stream<List<CatalogEntryRow>> watchFavorites() {
    final f = _db.favoriteTable;
    final p = _db.pokemonTable;
    final pt = _db.pokemonTypeTable;
    final t = _db.typeTable;
    final query =
        _db.select(f).join([
          innerJoin(p, p.id.equalsExp(f.pokemonId)),
          leftOuterJoin(pt, pt.pokemonId.equalsExp(f.pokemonId)),
          leftOuterJoin(t, t.id.equalsExp(pt.typeId)),
        ])..orderBy([
          OrderingTerm.desc(f.createdAt),
          OrderingTerm.asc(p.id),
          OrderingTerm.asc(pt.slot),
        ]);
    return query.watch().map((rows) => groupByPokemon(_db, rows));
  }

  Stream<Set<int>> watchFavoriteIds() => _db
      .select(_db.favoriteTable)
      .watch()
      .map((rows) => {for (final r in rows) r.pokemonId});

  // Borrar y, si no había nada que borrar, insertar: la pregunta y la acción
  // van en un solo paso, así dos toques seguidos no insertan dos veces.
  Future<void> toggle(int id, {required DateTime now}) =>
      _db.transaction(() async {
        final deleted = await (_db.delete(
          _db.favoriteTable,
        )..where((f) => f.pokemonId.equals(id))).go();
        if (deleted == 0) {
          await _db
              .into(_db.favoriteTable)
              .insert(
                FavoriteTableCompanion(
                  pokemonId: Value(id),
                  createdAt: Value(now),
                ),
              );
        }
      });
}

final favoritesLocalDataSourceProvider = Provider<FavoritesLocalDataSource>(
  (ref) => FavoritesLocalDataSource(ref.watch(appDatabaseProvider)),
);
