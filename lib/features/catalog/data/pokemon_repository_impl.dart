import '../../../core/error/failure_mapper.dart';
import '../../../core/sync/sync_status.dart';
import '../domain/catalog_query.dart';
import '../domain/catalog_sync_info.dart';
import '../domain/pokemon.dart';
import '../domain/pokemon_repository.dart';
import 'catalog_sync_service.dart';
import 'datasources/catalog_local_data_source.dart';
import 'integrity_service.dart';
import 'mappers/pokemon_row_mapper.dart';

class PokemonRepositoryImpl implements PokemonRepository {
  PokemonRepositoryImpl(this._local, this._sync, this._integrity);

  final CatalogLocalDataSource _local;
  final CatalogSyncService _sync;
  final IntegrityService _integrity;

  @override
  Stream<List<Pokemon>> watchCatalog(CatalogQuery query) => _local
      .watchCatalog(query)
      .map((rows) => [for (final row in rows) row.toEntity()]);

  @override
  Stream<List<String>> watchTypes() => _local.watchTypes();

  @override
  Stream<List<int>> watchGenerations() => _local.watchGenerations();

  @override
  Stream<int> watchLocalCount() => _local.watchLocalCount();

  @override
  Stream<CatalogSyncInfo> watchSyncInfo() => _local.watchMeta().map(
    (meta) => CatalogSyncInfo(
      status: meta?.status ?? SyncStatus.idle,
      lastSuccessAt: meta?.lastSuccessAt,
      remoteTotal: meta?.remoteTotal,
    ),
  );

  @override
  Future<void> refresh({bool force = false}) async {
    try {
      await _sync.sync(force: force);
    } catch (e) {
      throw toFailure(e);
    }
  }

  @override
  Future<void> recoverInterruptedSync() => _sync.recoverInterrupted();

  @override
  Future<int> verifyIntegrity() async {
    try {
      return await _integrity.checkAll();
    } catch (e) {
      throw toFailure(e);
    }
  }
}
