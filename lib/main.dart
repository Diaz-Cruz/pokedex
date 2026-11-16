import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'features/catalog/data/catalog_sync_service.dart';
import 'features/catalog/data/datasources/catalog_local_data_source.dart';
import 'features/catalog/data/pokemon_repository_impl.dart';
import 'features/catalog/presentation/providers/catalog_providers.dart';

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
      ],
      child: const PokedexApp(),
    ),
  );
}
