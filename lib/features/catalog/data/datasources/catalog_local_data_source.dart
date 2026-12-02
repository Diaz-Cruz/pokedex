import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/database_provider.dart';
import '../../../../core/sync/sync_status.dart';
import '../../domain/catalog_query.dart';
import '../dto/catalog_page_dto.dart';
import '../integrity/fingerprint.dart';
import '../mappers/pokemon_dto_mapper.dart';
import 'search_term.dart';

typedef CatalogEntryRow = ({PokemonRow pokemon, List<String> types});

// El join trae una fila por cada tipo de cada Pokémon: se agrupan por id,
// conservando el orden en que llegan.
List<CatalogEntryRow> groupByPokemon(AppDatabase db, List<TypedResult> rows) {
  final byId = <int, CatalogEntryRow>{};
  for (final row in rows) {
    final pokemon = row.readTable(db.pokemonTable);
    final type = row.readTableOrNull(db.typeTable);
    final entry = byId.putIfAbsent(
      pokemon.id,
      () => (pokemon: pokemon, types: <String>[]),
    );
    if (type != null) entry.types.add(type.name);
  }
  return byId.values.toList();
}

class CatalogLocalDataSource {
  CatalogLocalDataSource(this._db);

  final AppDatabase _db;
  static const catalogKey = 'catalog';

  Future<SyncMetadataRow?> getMeta() => (_db.select(
    _db.syncMetadataTable,
  )..where((m) => m.resourceKey.equals(catalogKey))).getSingleOrNull();

  // La consulta del usuario se traduce a WHERE y ORDER BY. Cada filtro
  // ausente simplemente no añade condición.
  Stream<List<CatalogEntryRow>> watchCatalog(CatalogQuery q) {
    final p = _db.pokemonTable;
    final pt = _db.pokemonTypeTable;
    final t = _db.typeTable;

    final query = _db.select(p).join([
      leftOuterJoin(pt, pt.pokemonId.equalsExp(p.id)),
      leftOuterJoin(t, t.id.equalsExp(pt.typeId)),
    ]);

    Expression<bool> where = p.isDefault.equals(true);

    final term = normalizeSearch(q.search);
    if (term.isNotEmpty) where = where & p.name.like('%$term%');

    final type = q.type;
    if (type != null) {
      // Subconsulta y no un WHERE sobre el join: así el Pokémon conserva
      // todos sus tipos, no solo la fila del tipo filtrado.
      final withType =
          _db.selectOnly(pt).join([innerJoin(t, t.id.equalsExp(pt.typeId))])
            ..addColumns([pt.pokemonId])
            ..where(t.name.equals(type));
      where = where & p.id.isInQuery(withType);
    }

    final generation = q.generation;
    if (generation != null) {
      where = where & p.generationId.equals(generation);
    }

    query
      ..where(where)
      ..orderBy([
        ...switch (q.sort) {
          CatalogSort.number => [OrderingTerm.asc(p.id)],
          CatalogSort.name => [OrderingTerm.asc(p.name)],
          // De mayor a menor; en caso de empate, por número.
          CatalogSort.statTotal => [
            OrderingTerm.desc(p.baseStatTotal),
            OrderingTerm.asc(p.id),
          ],
        },
        OrderingTerm.asc(pt.slot),
      ]);

    return query.watch().map((rows) => groupByPokemon(_db, rows));
  }

  Stream<List<String>> watchTypes() =>
      (_db.select(_db.typeTable)..orderBy([(t) => OrderingTerm.asc(t.name)]))
          .watch()
          .map((rows) => [for (final r in rows) r.name]);

  Stream<List<int>> watchGenerations() {
    final p = _db.pokemonTable;
    final query = _db.selectOnly(p, distinct: true)
      ..addColumns([p.generationId])
      ..where(p.isDefault.equals(true) & p.generationId.isNotNull())
      ..orderBy([OrderingTerm.asc(p.generationId)]);
    return query.watch().map(
      (rows) => [for (final r in rows) r.read(p.generationId)!],
    );
  }

  Stream<int> watchLocalCount() {
    final p = _db.pokemonTable;
    final count = p.id.count();
    final query = _db.selectOnly(p)
      ..addColumns([count])
      ..where(p.isDefault.equals(true));
    return query.watchSingle().map((row) => row.read(count) ?? 0);
  }

  // Todo el catálogo leído de la base, en un orden fijo. Solo entra lo que
  // viene de PokeAPI: los favoritos quedan fuera.
  Future<String> catalogFingerprint() async {
    final rows = await watchCatalog(const CatalogQuery()).first;
    return fingerprint([
      for (final r in rows)
        [
          r.pokemon.id,
          r.pokemon.name,
          r.pokemon.generationId,
          r.pokemon.baseStatTotal,
          r.types,
        ],
    ]);
  }

  Future<void> setContentHash(String hash) =>
      (_db.update(_db.syncMetadataTable)
            ..where((m) => m.resourceKey.equals(catalogKey)))
          .write(SyncMetadataTableCompanion(contentHash: Value(hash)));

  // Cualquier recurso que quedó a medias al cerrarse la app. updates avisa
  // a Drift de la tabla tocada, para que los watch() emitan.
  Future<int> markInterruptedAsFailed() => _db.customUpdate(
    "UPDATE sync_metadata SET status = 'failed' "
    "WHERE status IN ('syncing', 'waitingRetry')",
    updates: {_db.syncMetadataTable},
  );

  Stream<SyncMetadataRow?> watchMeta() => (_db.select(
    _db.syncMetadataTable,
  )..where((m) => m.resourceKey.equals(catalogKey))).watchSingleOrNull();

  // La página y el punto de reanudación se guardan en la misma transacción:
  // si la app muere a mitad, o quedaron los dos o ninguno, y el sync retoma
  // justo donde iba.
  Future<void> savePage(
    CatalogPageDto page, {
    required int nextOffset,
    required DateTime now,
  }) {
    final ids = [for (final p in page.pokemon) p.id];
    final types = {
      for (final p in page.pokemon)
        for (final t in p.types) t.typeId: t,
    }.values;

    return _db.batch((b) {
      // Upsert y no REPLACE: REPLACE borra la fila y la vuelve a crear, y
      // con un favorito apuntando a ese Pokémon la clave foránea lo impide.
      b.insertAllOnConflictUpdate(_db.typeTable, [
        for (final t in types) t.toTypeCompanion(),
      ]);
      b.insertAllOnConflictUpdate(_db.pokemonTable, [
        for (final p in page.pokemon) p.toCompanion(now),
      ]);
      b.deleteWhere(_db.pokemonTypeTable, (l) => l.pokemonId.isIn(ids));
      b.insertAll(_db.pokemonTypeTable, [
        for (final p in page.pokemon) ...p.toTypeLinks(),
      ]);
      b.insertAllOnConflictUpdate(_db.syncMetadataTable, [
        SyncMetadataTableCompanion(
          resourceKey: const Value(catalogKey),
          status: const Value(SyncStatus.syncing),
          nextOffset: Value(nextOffset),
          remoteTotal: Value(page.total),
        ),
      ]);
    });
  }

  Future<void> setStatus(SyncStatus status) => _db
      .into(_db.syncMetadataTable)
      .insertOnConflictUpdate(
        SyncMetadataTableCompanion(
          resourceKey: const Value(catalogKey),
          status: Value(status),
        ),
      );

  Future<void> markCompleted(DateTime now) => _db
      .into(_db.syncMetadataTable)
      .insertOnConflictUpdate(
        SyncMetadataTableCompanion(
          resourceKey: const Value(catalogKey),
          status: const Value(SyncStatus.completed),
          nextOffset: const Value(0),
          lastSuccessAt: Value(now),
        ),
      );
}

final catalogLocalDataSourceProvider = Provider<CatalogLocalDataSource>(
  (ref) => CatalogLocalDataSource(ref.watch(appDatabaseProvider)),
);
