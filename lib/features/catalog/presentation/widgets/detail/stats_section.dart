import 'package:flutter/material.dart';

import '../../../domain/pokemon_detail.dart';
import '../../format/detail_format.dart';

class StatsSection extends StatelessWidget {
  const StatsSection({super.key, required this.stats, required this.total});

  final List<PokemonStat> stats;
  final int total;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      children: [
        for (final s in stats)
          Semantics(
            label:
                '${statLabel(s.name)}: ${s.value}, '
                '${(s.ratio * 100).round()} por ciento',
            excludeSemantics: true,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Expanded(flex: 2, child: Text(statLabel(s.name))),
                  Expanded(
                    flex: 3,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: s.ratio,
                        minHeight: 8,
                      ),
                    ),
                  ),
                  // Ancho proporcional y texto a la derecha: todas las barras
                  // miden lo mismo aunque el valor tenga dos o tres cifras.
                  Expanded(
                    flex: 2,
                    child: Text(statValueText(s), textAlign: TextAlign.end),
                  ),
                ],
              ),
            ),
          ),
        const Divider(),
        Row(
          children: [
            Text('Total', style: text.titleSmall),
            const Spacer(),
            Text('$total', style: text.titleSmall),
          ],
        ),
      ],
    );
  }
}
