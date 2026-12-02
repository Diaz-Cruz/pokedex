import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/sync/sync_status.dart';
import '../../domain/catalog_sync_info.dart';
import '../../domain/pokemon.dart';
import '../../domain/pokemon_repository.dart';
import 'catalog_query_controller.dart';

final pokemonRepositoryProvider = Provider<PokemonRepository>(
  (ref) => throw UnimplementedError(
    'pokemonRepositoryProvider se configura en main.dart',
  ),
);

// Cuando la consulta cambia, este provider se reconstruye: cierra el stream
// anterior y abre uno con la consulta nueva. Nadie le dice a la lista que
// recargue.
final catalogProvider = StreamProvider<List<Pokemon>>((ref) {
  final query = ref.watch(catalogQueryProvider).value;
  if (query == null) return const Stream.empty();
  return ref.watch(pokemonRepositoryProvider).watchCatalog(query);
});

final localCatalogCountProvider = StreamProvider<int>(
  (ref) => ref.watch(pokemonRepositoryProvider).watchLocalCount(),
);

final catalogTypesProvider = StreamProvider<List<String>>(
  (ref) => ref.watch(pokemonRepositoryProvider).watchTypes(),
);

final catalogGenerationsProvider = StreamProvider<List<int>>(
  (ref) => ref.watch(pokemonRepositoryProvider).watchGenerations(),
);

final catalogSyncInfoProvider = StreamProvider<CatalogSyncInfo>(
  (ref) => ref.watch(pokemonRepositoryProvider).watchSyncInfo(),
);

class CatalogRefreshController extends Notifier<Failure?> {
  @override
  Failure? build() => null;

  Future<void> refresh({bool force = false}) async {
    try {
      await ref.read(pokemonRepositoryProvider).refresh(force: force);
      state = null;
    } on Failure catch (failure) {
      state = failure;
    }
  }
}

final catalogRefreshProvider =
    NotifierProvider<CatalogRefreshController, Failure?>(
      CatalogRefreshController.new,
    );

sealed class CatalogViewState {
  const CatalogViewState();
}

final class CatalogLoading extends CatalogViewState {
  const CatalogLoading();
}

final class CatalogEmpty extends CatalogViewState {
  const CatalogEmpty();
}

// Hay Pokémon guardados, pero ninguno coincide con la búsqueda o los filtros.
final class CatalogNoResults extends CatalogViewState {
  const CatalogNoResults();
}

final class CatalogError extends CatalogViewState {
  const CatalogError(this.failure);
  final Failure? failure;
}

final class CatalogData extends CatalogViewState {
  const CatalogData(this.items, {required this.isSyncing, this.partial});
  final List<Pokemon> items;
  final bool isSyncing;

  // null si el catálogo local está completo.
  final ({int local, int? remote})? partial;
}

final catalogViewStateProvider = Provider<CatalogViewState>((ref) {
  final query = ref.watch(catalogQueryProvider).value;
  final items = ref.watch(catalogProvider).value;
  final info = ref.watch(catalogSyncInfoProvider).value;
  final localCount = ref.watch(localCatalogCountProvider).value;

  if (query == null || items == null || info == null || localCount == null) {
    return const CatalogLoading();
  }
  if (items.isNotEmpty) {
    return CatalogData(
      items,
      isSyncing:
          info.status == SyncStatus.syncing ||
          info.status == SyncStatus.waitingRetry,
      partial: _partial(info, localCount),
    );
  }
  // Lo decide el conteo total de la base, no la lista filtrada.
  if (localCount > 0) return const CatalogNoResults();
  return switch (info.status) {
    SyncStatus.failed => CatalogError(ref.watch(catalogRefreshProvider)),
    SyncStatus.completed => const CatalogEmpty(),
    SyncStatus.idle ||
    SyncStatus.syncing ||
    SyncStatus.waitingRetry => const CatalogLoading(),
  };
});

// Con total remoto conocido, es parcial mientras haya menos locales. Sin él
// (el primer sync nunca respondió), es parcial hasta que un sync termine.
({int local, int? remote})? _partial(CatalogSyncInfo info, int local) {
  final remote = info.remoteTotal;
  final complete = remote != null
      ? local >= remote
      : info.status == SyncStatus.completed;
  return complete ? null : (local: local, remote: remote);
}
