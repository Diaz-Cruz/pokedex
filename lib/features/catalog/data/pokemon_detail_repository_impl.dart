import '../../../core/error/failure_mapper.dart';
import '../domain/pokemon_detail.dart';
import '../domain/pokemon_detail_repository.dart';
import 'datasources/detail_local_data_source.dart';
import 'detail_sync_service.dart';
import 'integrity_service.dart';
import 'mappers/pokemon_detail_mapper.dart';

class PokemonDetailRepositoryImpl implements PokemonDetailRepository {
  PokemonDetailRepositoryImpl(this._local, this._sync, this._integrity);

  final DetailLocalDataSource _local;
  final DetailSyncService _sync;
  final IntegrityService _integrity;

  @override
  Stream<PokemonDetail?> watchDetail(int id) => _local
      .watchDetail(id)
      .asyncMap((rows) async => rows?.toEntity(await _local.getTypeNames()));

  @override
  Stream<List<PokemonMove>> watchMoves(
    int id, {
    required String versionGroup,
    required String method,
    required bool orderByLevel,
  }) => _local
      .watchMoves(
        id,
        versionGroup: versionGroup,
        method: method,
        orderByLevel: orderByLevel,
      )
      .map(
        (rows) => [
          for (final r in rows)
            PokemonMove(
              name: r.move.name,
              level: r.learn.level,
              method: r.learn.learnMethod,
            ),
        ],
      );

  @override
  Stream<List<String>> watchVersionGroups(int id) =>
      _local.watchVersionGroups(id);

  @override
  Future<void> refreshDetail(int id, {bool force = false}) async {
    try {
      await _sync.ensureTypeEfficacy();
      await _sync.syncDetail(id, force: force);
      // Si no hizo falta descargar, se comprueba que lo guardado siga intacto.
      await _integrity.checkDetail(id);
    } catch (e) {
      throw toFailure(e);
    }
  }
}
