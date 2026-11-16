import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/database_provider.dart';
import '../../../../core/sync/sync_status.dart';
import '../dto/catalog_page_dto.dart';
import '../mappers/pokemon_dto_mapper.dart';

class CatalogLocalDataSource {
  CatalogLocalDataSource(this._db);

  final AppDatabase _db;
  static const catalogKey = 'catalog';

  Future<SyncMetadataRow?> getMeta() => (_db.select(
    _db.syncMetadataTable,
  )..where((m) => m.resourceKey.equals(catalogKey))).getSingleOrNull();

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
