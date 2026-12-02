import 'package:flutter/material.dart';

import '../../../../core/ui/entrance.dart';
import '../../../../core/ui/insets.dart';
import '../../domain/pokemon.dart';
import 'pokemon_tile.dart';

// No se fija cuántas columnas hay, sino el ancho máximo de cada tarjeta:
// caben dos en un teléfono y las que entren en una tableta. El alto crece
// con el tamaño de letra para que nada se corte con el texto al 200 %.
SliverGridDelegate pokemonGridDelegate(BuildContext context) {
  // Android no amplía todos los tamaños por igual: la letra grande crece
  // menos que la pequeña. Escalar el alto como si fuera una letra de 132 lo
  // dejaría casi igual, así que se mide cuánto crece la letra más pequeña
  // de la tarjeta y se aplica ese factor.
  const smallest = 11.0;
  final factor = MediaQuery.textScalerOf(context).scale(smallest) / smallest;
  return SliverGridDelegateWithMaxCrossAxisExtent(
    maxCrossAxisExtent: 220,
    mainAxisExtent: 132 * factor,
    mainAxisSpacing: Insets.s,
    crossAxisSpacing: Insets.s,
  );
}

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
      padding: const EdgeInsets.all(Insets.m),
      sliver: SliverGrid.builder(
        gridDelegate: pokemonGridDelegate(context),
        itemCount: items.length,
        itemBuilder: (context, index) {
          final pokemon = items[index];
          final tile = PokemonTile(
            pokemon: pokemon,
            isFavorite: favoriteIds.contains(pokemon.id),
            onTap: () => onTap(pokemon),
          );
          // Solo la primera pantalla entra escalonada; el resto aparece al
          // desplazar y animarlo estorbaría.
          return index < 8 ? entrance(context, tile, index: index) : tile;
        },
      ),
    );
  }
}
