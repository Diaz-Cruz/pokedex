import 'package:flutter/material.dart';

import '../../../domain/pokemon_detail.dart';
import '../../format/detail_format.dart';
import '../../format/pokemon_format.dart';

class MetadataSection extends StatelessWidget {
  const MetadataSection({super.key, required this.detail});

  final PokemonDetail detail;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 24,
          runSpacing: 12,
          children: [
            _Fact('Altura', formatHeight(detail.heightM)),
            _Fact('Peso', formatWeight(detail.weightKg)),
            _Fact(
              'Grupos huevo',
              detail.eggGroups.isEmpty
                  ? '—'
                  : detail.eggGroups.map(formatApiName).join(', '),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text('Aparece en', style: text.titleSmall),
        const SizedBox(height: 8),
        if (detail.games.isEmpty)
          const Text('Sin datos de juegos.')
        else
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final g in detail.games)
                // Etiqueta ligera: son decenas y un Chip de Material ocuparía
                // más de una pantalla.
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: Theme.of(context).colorScheme.outlineVariant,
                    ),
                  ),
                  child: Text(formatApiName(g), style: text.labelMedium),
                ),
            ],
          ),
      ],
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: text.labelMedium),
        Text(value, style: text.bodyLarge),
      ],
    );
  }
}
