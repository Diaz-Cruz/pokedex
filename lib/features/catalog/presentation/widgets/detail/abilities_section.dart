import 'package:flutter/material.dart';

import '../../../domain/pokemon_detail.dart';
import '../../format/detail_format.dart';
import '../../format/pokemon_format.dart';

class AbilitiesSection extends StatelessWidget {
  const AbilitiesSection({super.key, required this.abilities});

  final List<PokemonAbility> abilities;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final a in abilities)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(formatApiName(a.name), style: text.titleSmall),
                    if (a.isHidden)
                      const Chip(
                        avatar: Icon(Icons.visibility_off_outlined, size: 16),
                        label: Text('Oculta'),
                        visualDensity: VisualDensity.compact,
                      ),
                  ],
                ),
                Text(
                  a.effect == null
                      ? 'Sin descripción disponible.'
                      : summarize(a.effect!),
                  style: text.bodyMedium,
                ),
              ],
            ),
          ),
      ],
    );
  }
}
