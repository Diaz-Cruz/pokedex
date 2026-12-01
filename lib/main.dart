import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'features/catalog/data/catalog_sync_service.dart';
import 'features/catalog/data/datasources/catalog_local_data_source.dart';
import 'features/catalog/data/datasources/detail_local_data_source.dart';
import 'features/catalog/data/detail_sync_service.dart';
import 'features/catalog/data/pokemon_detail_repository_impl.dart';
import 'features/catalog/data/pokemon_repository_impl.dart';
import 'features/catalog/presentation/providers/catalog_providers.dart';
import 'features/catalog/presentation/providers/detail_providers.dart';
import 'features/favorites/data/favorites_local_data_source.dart';
import 'features/favorites/data/favorites_repository_impl.dart';
import 'features/favorites/presentation/providers/favorites_providers.dart';

void main() {
  runApp(
    ProviderScope(
      overrides: [
        pokemonRepositoryProvider.overrideWith(
          (ref) => PokemonRepositoryImpl(
            ref.watch(catalogLocalDataSourceProvider),
            ref.watch(catalogSyncServiceProvider),
          ),
        ),
        pokemonDetailRepositoryProvider.overrideWith(
          (ref) => PokemonDetailRepositoryImpl(
            ref.watch(detailLocalDataSourceProvider),
            ref.watch(detailSyncServiceProvider),
          ),
        ),
        favoritesRepositoryProvider.overrideWith(
          (ref) => FavoritesRepositoryImpl(
            ref.watch(favoritesLocalDataSourceProvider),
          ),
        ),
      ],
      child: const PokedexApp(),
    ),
  );
}
