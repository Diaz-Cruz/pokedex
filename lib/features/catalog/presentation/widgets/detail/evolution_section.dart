import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../../core/network/sprite_urls.dart';
import '../../../domain/pokemon_detail.dart';
import '../../format/detail_format.dart';
import '../../format/evolution_stages.dart';
import '../../format/pokemon_format.dart';
import '../../navigation/detail_navigation.dart';
import '../pokemon_image.dart';

class EvolutionSection extends StatelessWidget {
  const EvolutionSection({
    super.key,
    required this.steps,
    required this.currentSpeciesId,
  });

  final List<EvolutionStep> steps;
  final int currentSpeciesId;

  @override
  Widget build(BuildContext context) {
    if (steps.length <= 1) return const Text('No evoluciona.');

    // Cada etapa es una fila; una rama son varias especies en la misma fila.
    final stages = evolutionStages(steps);
    return SizedBox(
      width: double.infinity,
      child: Column(
        children: [
          for (var i = 0; i < stages.length; i++) ...[
            if (i > 0)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 4),
                child: Icon(Icons.arrow_downward, size: 20),
              ),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 12,
              runSpacing: 12,
              children: [
                for (final s in stages[i])
                  _EvolutionNode(
                    step: s,
                    isCurrent: s.speciesId == currentSpeciesId,
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _EvolutionNode extends StatelessWidget {
  const _EvolutionNode({required this.step, required this.isCurrent});

  final EvolutionStep step;
  final bool isCurrent;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final name = formatApiName(step.name);
    final trigger = evolutionTriggerText(step);

    return Semantics(
      button: !isCurrent,
      selected: isCurrent,
      label: [
        name,
        if (trigger.isNotEmpty) trigger,
        if (isCurrent) 'actual',
      ].join(', '),
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: isCurrent
            ? null
            : () => context.push(detailPathFor(context, step.speciesId)),
        child: Container(
          width: 104,
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isCurrent ? scheme.primary : scheme.outlineVariant,
              width: isCurrent ? 2 : 1,
            ),
          ),
          child: Column(
            children: [
              // El id de una especie coincide con el de su forma por defecto.
              PokemonImage(
                url: officialArtworkUrl(step.speciesId),
                animatedUrl: animatedSpriteUrl(step.speciesId),
                size: 64,
              ),
              Text(name, textAlign: TextAlign.center),
              if (trigger.isNotEmpty)
                Text(
                  trigger,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
