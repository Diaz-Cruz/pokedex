import 'package:flutter/material.dart';

import '../type_chip.dart';

class MatchupsSection extends StatelessWidget {
  const MatchupsSection({super.key, required this.matchups});

  final Map<String, double> matchups;

  // Los neutros (×1) no se muestran.
  static const _groups = [
    (4.0, 'Muy débil (×4)'),
    (2.0, 'Débil (×2)'),
    (0.5, 'Resistente (×0.5)'),
    (0.25, 'Muy resistente (×0.25)'),
    (0.0, 'Inmune (×0)'),
  ];

  @override
  Widget build(BuildContext context) {
    if (matchups.isEmpty) {
      return const Text(
        'Las debilidades aparecerán cuando se descargue la tabla de tipos '
        '(necesita conexión una sola vez).',
      );
    }

    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (multiplier, label) in _groups)
          if (_typesWith(multiplier) case final types when types.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: text.labelLarge),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [for (final t in types) TypeChip(t)],
                  ),
                ],
              ),
            ),
      ],
    );
  }

  // Comparar con == es seguro: 4, 2, 0.5, 0.25 y 0 son exactos en binario.
  List<String> _typesWith(double multiplier) => [
    for (final e in matchups.entries)
      if (e.value == multiplier) e.key,
  ]..sort();
}
