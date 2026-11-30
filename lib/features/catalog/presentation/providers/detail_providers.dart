import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/failure.dart';
import '../../domain/pokemon_detail.dart';
import '../../domain/pokemon_detail_repository.dart';

final pokemonDetailRepositoryProvider = Provider<PokemonDetailRepository>(
  (ref) => throw UnimplementedError(
    'pokemonDetailRepositoryProvider se configura en main.dart',
  ),
);

final pokemonDetailProvider = StreamProvider.autoDispose
    .family<PokemonDetail?, int>(
      (ref, id) => ref.watch(pokemonDetailRepositoryProvider).watchDetail(id),
    );

class DetailRefreshController extends Notifier<Failure?> {
  DetailRefreshController(this.pokemonId);

  final int pokemonId;

  @override
  Failure? build() => null;

  Future<void> refresh({bool force = false}) async {
    try {
      await ref
          .read(pokemonDetailRepositoryProvider)
          .refreshDetail(pokemonId, force: force);
      if (ref.mounted) state = null;
    } on Failure catch (failure) {
      if (ref.mounted) state = failure;
    }
  }
}

final detailRefreshProvider = NotifierProvider.autoDispose
    .family<DetailRefreshController, Failure?, int>(
      DetailRefreshController.new,
    );
