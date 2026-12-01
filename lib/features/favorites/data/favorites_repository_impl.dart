import 'package:flutter/foundation.dart';

import '../../../core/error/failure_mapper.dart';
import '../domain/favorites_repository.dart';
import 'favorites_local_data_source.dart';

class FavoritesRepositoryImpl implements FavoritesRepository {
  FavoritesRepositoryImpl(this._local);

  final FavoritesLocalDataSource _local;

  @override
  Stream<bool> watchIsFavorite(int pokemonId) =>
      _local.watchIsFavorite(pokemonId);

  @override
  Future<void> toggle(int pokemonId) async {
    final watch = Stopwatch()..start();
    try {
      await _local.toggle(pokemonId, now: DateTime.now());
    } catch (e) {
      throw toFailure(e);
    }
    // Evidencia de que la persistencia tarda menos de 150 ms.
    debugPrint(
      '[favoritos] toggle #$pokemonId en ${watch.elapsedMilliseconds} ms',
    );
  }
}
