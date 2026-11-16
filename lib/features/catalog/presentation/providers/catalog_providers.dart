import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/sync/sync_status.dart';
import '../../domain/catalog_sync_info.dart';
import '../../domain/pokemon.dart';
import '../../domain/pokemon_repository.dart';

final pokemonRepositoryProvider = Provider<PokemonRepository>(
  (ref) => throw UnimplementedError(
    'pokemonRepositoryProvider se configura en main.dart',
  ),
);

final catalogProvider = StreamProvider<List<Pokemon>>(
  (ref) => ref.watch(pokemonRepositoryProvider).watchCatalog(),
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

final class CatalogError extends CatalogViewState {
  const CatalogError(this.failure);
  final Failure? failure;
}

final class CatalogData extends CatalogViewState {
  const CatalogData(this.items, {required this.isSyncing});
  final List<Pokemon> items;
  final bool isSyncing;
}

final catalogViewStateProvider = Provider<CatalogViewState>((ref) {
  final items = ref.watch(catalogProvider).value;
  final info = ref.watch(catalogSyncInfoProvider).value;

  if (items == null || info == null) return const CatalogLoading();
  if (items.isNotEmpty) {
    return CatalogData(items, isSyncing: info.status == SyncStatus.syncing);
  }
  return switch (info.status) {
    SyncStatus.failed => CatalogError(ref.watch(catalogRefreshProvider)),
    SyncStatus.completed => const CatalogEmpty(),
    SyncStatus.idle || SyncStatus.syncing => const CatalogLoading(),
  };
});
