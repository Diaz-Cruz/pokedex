import 'package:flutter/material.dart';

import '../../domain/pokemon.dart';
import '../format/pokemon_format.dart';
import 'pokemon_image.dart';
import 'type_chip.dart';

class PokemonTile extends StatelessWidget {
  const PokemonTile({super.key, required this.pokemon});

  final Pokemon pokemon;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final name = formatApiName(pokemon.name);
    final types = pokemon.types.map(formatApiName).join(' y ');

    return Semantics(
      label: 'Número ${pokemon.id}, $name, tipo $types',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          children: [
            PokemonImage(url: pokemon.imageUrl),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    formatDexNumber(pokemon.id),
                    style: textTheme.labelMedium,
                  ),
                  Text(
                    name,
                    style: textTheme.titleMedium,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [for (final t in pokemon.types) TypeChip(t)],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
