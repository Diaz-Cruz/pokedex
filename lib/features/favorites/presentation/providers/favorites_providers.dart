import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../catalog/domain/pokemon.dart';
import '../../domain/favorites_repository.dart';

final favoritesRepositoryProvider = Provider<FavoritesRepository>(
  (ref) => throw UnimplementedError(
    'favoritesRepositoryProvider se configura en main.dart',
  ),
);

final isFavoriteProvider = StreamProvider.autoDispose.family<bool, int>(
  (ref, id) => ref.watch(favoritesRepositoryProvider).watchIsFavorite(id),
);

final favoritesProvider = StreamProvider<List<Pokemon>>(
  (ref) => ref.watch(favoritesRepositoryProvider).watchFavorites(),
);

final favoriteIdsProvider = StreamProvider<Set<int>>(
  (ref) => ref.watch(favoritesRepositoryProvider).watchFavoriteIds(),
);
