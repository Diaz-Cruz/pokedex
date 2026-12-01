import 'package:flutter/material.dart';

import '../../domain/pokemon.dart';
import 'pokemon_tile.dart';

// La cuadrícula de tarjetas que comparten el catálogo y favoritos. Solo se
// construyen las tarjetas visibles.
class PokemonSliverGrid extends StatelessWidget {
  const PokemonSliverGrid({
    super.key,
    required this.items,
    required this.favoriteIds,
    required this.onTap,
  });

  final List<Pokemon> items;
  final Set<int> favoriteIds;
  final void Function(Pokemon pokemon) onTap;

  @override
  Widget build(BuildContext context) {
    return SliverPadding(
      padding: const EdgeInsets.all(12),
      sliver: SliverGrid.builder(
        gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 220,
          mainAxisExtent: MediaQuery.textScalerOf(context).scale(124),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
        ),
        itemCount: items.length,
        itemBuilder: (context, index) {
          final pokemon = items[index];
          return PokemonTile(
            pokemon: pokemon,
            isFavorite: favoriteIds.contains(pokemon.id),
            onTap: () => onTap(pokemon),
          );
        },
      ),
    );
  }
}
