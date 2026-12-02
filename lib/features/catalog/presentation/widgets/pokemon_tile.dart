import 'package:flutter/material.dart';

import '../../../../core/ui/contrast.dart';
import '../../domain/pokemon.dart';
import '../format/pokemon_format.dart';
import '../format/type_colors.dart';
import 'pokemon_image.dart';
import 'type_chip.dart';
import 'type_icon.dart';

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
    // Blanco o negro según el fondo: el contraste se calcula, no se estima.
    final foreground = readableOn(background);
    // El degradado se aleja del color del texto (más oscuro bajo letra
    // blanca, más claro bajo letra negra): el contraste solo puede subir.
    final shade = Color.lerp(background, readableOn(foreground), 0.22)!;

    return Material(
      color: background,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Semantics(
          button: onTap != null,
          label:
              'Número ${pokemon.id}, $name, tipo $types'
              '${isFavorite ? ', favorito' : ''}',
          excludeSemantics: true,
          child: Ink(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [background, shade],
              ),
            ),
            child: Stack(
              children: [
                // Marca de agua con el icono del tipo, en el tono contrario
                // al texto: si un nombre largo la pisa, el contraste no baja.
                if (pokemon.types.isNotEmpty)
                  Positioned(
                    right: -18,
                    bottom: -18,
                    child: TypeIcon(
                      pokemon.types.first,
                      size: 124,
                      color: readableOn(foreground).withValues(alpha: 0.18),
                    ),
                  ),
                Positioned(
                  right: 4,
                  bottom: 4,
                  child: PokemonImage(
                    url: pokemon.imageUrl,
                    size: 84,
                    heroTag: 'pokemon-image-${pokemon.id}',
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // El número va en el flujo, encima del nombre: con la
                      // letra ampliada baja al nombre en vez de pisarlo.
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          if (isFavorite) ...[
                            Icon(Icons.favorite, size: 16, color: foreground),
                            const SizedBox(width: 4),
                          ],
                          Text(
                            formatDexNumber(pokemon.id),
                            style: textTheme.labelMedium?.copyWith(
                              color: foreground,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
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
      ),
    );
  }
}
