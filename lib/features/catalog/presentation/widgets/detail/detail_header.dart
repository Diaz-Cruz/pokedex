import 'package:flutter/material.dart';

import '../../../../../core/network/sprite_urls.dart';
import '../../../domain/pokemon_detail.dart';
import '../../format/pokemon_format.dart';
import '../pokemon_image.dart';
import '../type_chip.dart';
import 'form_selector.dart';

class DetailHeader extends StatefulWidget {
  const DetailHeader({super.key, required this.pokemonId, this.detail});

  final int pokemonId;

  // Nulo mientras el detalle se descarga: la imagen ya se dibuja, para que
  // la animación Hero tenga destino desde el primer frame.
  final PokemonDetail? detail;

  @override
  State<DetailHeader> createState() => _DetailHeaderState();
}

class _DetailHeaderState extends State<DetailHeader> {
  bool _shiny = false;

  @override
  Widget build(BuildContext context) {
    final d = widget.detail;
    final text = Theme.of(context).textTheme;
    final hasShiny = d?.shinyImageUrl != null;
    final name = d == null ? null : formatApiName(d.name);

    final String? imageUrl;
    if (d == null) {
      imageUrl = officialArtworkUrl(widget.pokemonId);
    } else {
      imageUrl = _shiny && hasShiny ? d.shinyImageUrl : d.imageUrl;
    }

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          PokemonImage(
            url: imageUrl,
            size: 200,
            heroTag: 'pokemon-image-${widget.pokemonId}',
            semanticLabel: name == null
                ? 'Imagen del Pokémon'
                : 'Imagen de $name${_shiny ? ', versión shiny' : ''}',
          ),
          if (d != null && name != null) ...[
            const SizedBox(height: 8),
            Text(formatDexNumber(d.speciesId), style: text.labelLarge),
            Text(name, style: text.headlineSmall, textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Wrap(spacing: 8, children: [for (final t in d.types) TypeChip(t)]),
            if (hasShiny) ...[
              const SizedBox(height: 12),
              FilterChip(
                avatar: const Icon(Icons.auto_awesome, size: 18),
                label: const Text('Shiny'),
                selected: _shiny,
                onSelected: (value) => setState(() => _shiny = value),
              ),
            ],
            if (d.forms.length > 1) ...[
              const SizedBox(height: 16),
              FormSelector(forms: d.forms, currentId: d.id),
            ],
          ],
        ],
      ),
    );
  }
}
