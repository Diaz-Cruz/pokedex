import 'package:flutter/material.dart';

import '../../domain/pokemon.dart';
import '../format/pokemon_format.dart';
import '../format/type_colors.dart';
import 'pokemon_image.dart';
import 'type_chip.dart';

class PokemonTile extends StatelessWidget {
  const PokemonTile({
    super.key,
    required this.pokemon,
    this.isFavorite = false,
    this.onTap,
  });

  final Pokemon pokemon;
  final bool isFavorite;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final name = formatApiName(pokemon.name);
    final types = pokemon.types.map(formatApiName).join(' y ');
    final background = pokemon.types.isEmpty
        ? Colors.grey
        : typeColors[pokemon.types.first] ?? Colors.grey;
    final foreground =
        ThemeData.estimateBrightnessForColor(background) == Brightness.dark
        ? Colors.white
        : Colors.black87;

    return Material(
      color: background,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Semantics(
          button: onTap != null,
          label:
              'Número ${pokemon.id}, $name, tipo $types'
              '${isFavorite ? ', favorito' : ''}',
          excludeSemantics: true,
          child: Stack(
            children: [
              Positioned(
                right: -12,
                bottom: -12,
                child: Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.25),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              Positioned(
                right: 4,
                bottom: 4,
                child: PokemonImage(
                  url: pokemon.imageUrl,
                  size: 76,
                  heroTag: 'pokemon-image-${pokemon.id}',
                ),
              ),
              Positioned(
                top: 10,
                right: 12,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (isFavorite) ...[
                      Icon(Icons.favorite, size: 16, color: foreground),
                      const SizedBox(width: 4),
                    ],
                    Text(
                      formatDexNumber(pokemon.id),
                      style: textTheme.labelMedium?.copyWith(
                        color: foreground.withValues(alpha: 0.6),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 26, 12, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: textTheme.titleMedium?.copyWith(
                        color: foreground,
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6),
                    for (final t in pokemon.types)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: TypeChip(t, color: foreground),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
