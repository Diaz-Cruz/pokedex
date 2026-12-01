import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/favorites_repository.dart';

final favoritesRepositoryProvider = Provider<FavoritesRepository>(
  (ref) => throw UnimplementedError(
    'favoritesRepositoryProvider se configura en main.dart',
  ),
);

final isFavoriteProvider = StreamProvider.autoDispose.family<bool, int>(
  (ref, id) => ref.watch(favoritesRepositoryProvider).watchIsFavorite(id),
);
