import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/ui/empty_state_view.dart';
import '../../../catalog/presentation/widgets/pokemon_grid.dart';
import '../providers/favorites_providers.dart';

class FavoritesScreen extends ConsumerWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favorites = ref.watch(favoritesProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Favoritos')),
      body: switch (favorites) {
        AsyncData(:final value) when value.isEmpty => EmptyStateView(
          icon: Icons.favorite_outline,
          message:
              'Aún no tienes favoritos. Toca el corazón en el detalle de un '
              'Pokémon.',
          actionLabel: 'Ir al catálogo',
          onAction: () => context.go('/catalog'),
        ),
        AsyncData(:final value) => CustomScrollView(
          slivers: [
            PokemonSliverGrid(
              items: value,
              favoriteIds: {for (final p in value) p.id},
              // Dentro de la pestaña Favoritos, no la del catálogo.
              onTap: (pokemon) =>
                  context.go('/favorites/pokemon/${pokemon.id}'),
            ),
          ],
        ),
        AsyncError() => const EmptyStateView(
          icon: Icons.error_outline,
          message: 'No se pudieron leer los favoritos.',
        ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}
