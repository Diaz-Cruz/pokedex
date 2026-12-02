import 'package:flutter/material.dart';

import '../../../../../core/network/sprite_urls.dart';
import '../../../../../core/ui/insets.dart';
import '../../../domain/pokemon_detail.dart';
import '../../format/pokemon_format.dart';
import '../pokemon_image.dart';
import '../type_chip.dart';
import '../type_icon.dart';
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
  bool _animated = false;

  @override
  Widget build(BuildContext context) {
    final d = widget.detail;
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final hasShiny = d?.shinyImageUrl != null;
    final name = d == null ? null : formatApiName(d.name);

    final String? imageUrl;
    if (d == null) {
      imageUrl = officialArtworkUrl(widget.pokemonId);
    } else {
      imageUrl = _shiny && hasShiny ? d.shinyImageUrl : d.imageUrl;
    }

    // La cabecera continúa la barra superior: mismo color (el del tipo,
    // con su color de letra) y sin línea entre las dos.
    final block =
        Theme.of(context).appBarTheme.backgroundColor ?? scheme.primary;
    final ink = Theme.of(context).appBarTheme.foregroundColor ?? Colors.white;

    return Column(
      children: [
        Container(
          width: double.infinity,
          color: block,
          padding: const EdgeInsets.fromLTRB(Insets.m, 0, Insets.m, Insets.m),
          child: Column(
            children: [
              Stack(
                alignment: Alignment.center,
                children: [
                  // Detrás de la imagen, el icono de su tipo en grande; la
                  // separa del fondo. Mientras el detalle carga, un halo.
                  if (d != null && d.types.isNotEmpty)
                    TypeIcon(
                      d.types.first,
                      size: 216,
                      color: Colors.white.withValues(alpha: 0.2),
                    )
                  else
                    Container(
                      width: 208,
                      height: 208,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: 0.16),
                      ),
                    ),
                  PokemonImage(
                    url: imageUrl,
                    animatedUrl: _animated
                        ? animatedSpriteUrl(
                            widget.pokemonId,
                            shiny: _shiny && hasShiny,
                          )
                        : null,
                    size: 220,
                    heroTag: 'pokemon-image-${widget.pokemonId}',
                    semanticLabel: name == null
                        ? 'Imagen del Pokémon'
                        : 'Imagen de $name${_shiny ? ', versión shiny' : ''}',
                  ),
                ],
              ),
              if (d != null && name != null) ...[
                const SizedBox(height: Insets.s),
                Text(
                  name,
                  style: text.headlineMedium?.copyWith(
                    color: ink,
                    fontWeight: FontWeight.w800,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: Insets.s),
                Wrap(
                  spacing: Insets.s,
                  runSpacing: Insets.xs,
                  alignment: WrapAlignment.center,
                  children: [for (final t in d.types) TypeChip(t, color: ink)],
                ),
              ],
            ],
          ),
        ),
        // El contenido sube sobre el bloque de color como una hoja con las
        // esquinas redondeadas.
        Container(
          height: 28,
          color: block,
          child: Container(
            decoration: BoxDecoration(
              color: scheme.surface,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(28),
              ),
            ),
          ),
        ),
        if (d != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Insets.m),
            child: Column(
              children: [
                Wrap(
                  spacing: Insets.s,
                  alignment: WrapAlignment.center,
                  children: [
                    if (hasShiny)
                      FilterChip(
                        avatar: const Icon(Icons.auto_awesome, size: 18),
                        label: const Text('Shiny'),
                        selected: _shiny,
                        onSelected: (value) => setState(() => _shiny = value),
                      ),
                    // El sprite animado se descarga al pedirlo. Si no existe
                    // o no hay red, se queda la imagen fija.
                    if (!MediaQuery.disableAnimationsOf(context))
                      FilterChip(
                        avatar: const Icon(Icons.animation, size: 18),
                        label: const Text('Animado'),
                        selected: _animated,
                        onSelected: (value) =>
                            setState(() => _animated = value),
                      ),
                  ],
                ),
                if (d.forms.length > 1) ...[
                  const SizedBox(height: Insets.s),
                  FormSelector(forms: d.forms, currentId: d.id),
                ],
              ],
            ),
          ),
      ],
    );
  }
}
