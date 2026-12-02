import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'core/images/image_store.dart';
import 'features/catalog/data/catalog_sync_service.dart';
import 'features/catalog/data/datasources/catalog_local_data_source.dart';
import 'features/catalog/data/datasources/detail_local_data_source.dart';
import 'features/catalog/data/detail_sync_service.dart';
import 'features/catalog/data/integrity_service.dart';
import 'features/catalog/data/pokemon_detail_repository_impl.dart';
import 'features/catalog/data/pokemon_repository_impl.dart';
import 'features/catalog/presentation/providers/catalog_providers.dart';
import 'features/catalog/presentation/providers/detail_providers.dart';
import 'features/favorites/data/favorites_local_data_source.dart';
import 'features/favorites/data/favorites_repository_impl.dart';
import 'features/favorites/presentation/providers/favorites_providers.dart';
import 'features/trivia/data/trivia_local_data_source.dart';
import 'features/trivia/data/trivia_repository_impl.dart';
import 'features/trivia/presentation/providers/trivia_providers.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Tope de la caché de imágenes ya decodificadas: 60 MB.
  PaintingBinding.instance.imageCache.maximumSizeBytes = 60 << 20;

  runApp(
    ProviderScope(
      overrides: [
        pokemonRepositoryProvider.overrideWith(
          (ref) => PokemonRepositoryImpl(
            ref.watch(catalogLocalDataSourceProvider),
            ref.watch(catalogSyncServiceProvider),
            ref.watch(integrityServiceProvider),
          ),
        ),
        pokemonDetailRepositoryProvider.overrideWith(
          (ref) => PokemonDetailRepositoryImpl(
            ref.watch(detailLocalDataSourceProvider),
            ref.watch(detailSyncServiceProvider),
            ref.watch(integrityServiceProvider),
          ),
        ),
        favoritesRepositoryProvider.overrideWith(
          (ref) => FavoritesRepositoryImpl(
            ref.watch(favoritesLocalDataSourceProvider),
          ),
        ),
        triviaRepositoryProvider.overrideWith(
          (ref) => TriviaRepositoryImpl(
            ref.watch(triviaLocalDataSourceProvider),
            ref.watch(imageStoreProvider),
          ),
        ),
      ],
      child: const PokedexApp(),
    ),
  );
}
