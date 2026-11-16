import '../../../core/error/failure.dart';
import '../../../core/network/remote_exception.dart';
import '../../../core/sync/sync_status.dart';
import '../domain/catalog_sync_info.dart';
import '../domain/pokemon.dart';
import '../domain/pokemon_repository.dart';
import 'catalog_sync_service.dart';
import 'datasources/catalog_local_data_source.dart';
import 'mappers/pokemon_row_mapper.dart';

class PokemonRepositoryImpl implements PokemonRepository {
  PokemonRepositoryImpl(this._local, this._sync);

  final CatalogLocalDataSource _local;
  final CatalogSyncService _sync;

  @override
  Stream<List<Pokemon>> watchCatalog() => _local.watchCatalog().map(
    (rows) => [for (final row in rows) row.toEntity()],
  );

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
    } on RemoteException catch (e) {
      throw switch (e) {
        NoNetworkException() => const NetworkFailure(),
        RemoteTimeoutException() => const TimeoutFailure(),
        RateLimitedException(:final retryAfter) => RateLimitFailure(retryAfter),
        ServerErrorException() => const ServerFailure(),
        GraphQLQueryException() ||
        InvalidDataException() => const InvalidDataFailure(),
      };
    } catch (e) {
      throw UnexpectedFailure(e.toString());
    }
  }

  @override
  Future<void> recoverInterruptedSync() => _sync.recoverInterrupted();
}
