import 'package:flutter/material.dart';

import '../../../../core/ui/contrast.dart';
import '../../domain/pokemon_detail.dart';
import '../format/detail_format.dart';
import '../format/pokemon_format.dart';
import '../format/type_colors.dart';
import 'pokemon_image.dart';
import 'type_chip.dart';

class PokemonCard extends StatelessWidget {
  const PokemonCard({super.key, required this.detail});

  final PokemonDetail detail;

  @override
  Widget build(BuildContext context) {
    final type = detail.types.isEmpty
        ? Colors.grey
        : typeColors[detail.types.first] ?? Colors.grey;
    // Sobre un degradado un color de texto puede leerse arriba y no abajo.
    // El extremo claro ya admite texto blanco y el otro es más oscuro aún:
    // el blanco cumple en toda la tarjeta.
    final base = darkenForWhiteText(type);
    final dark = Color.lerp(base, Colors.black, 0.35)!;
    const ink = Colors.white;

    return Container(
      width: 320,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          colors: [base, dark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: DefaultTextStyle(
        style: const TextStyle(color: ink, fontSize: 14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    formatApiName(detail.name),
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Text(formatDexNumber(detail.speciesId)),
              ],
            ),
            Center(child: PokemonImage(url: detail.imageUrl, size: 180)),
            Wrap(
              spacing: 6,
              children: [for (final t in detail.types) TypeChip(t, color: ink)],
            ),
            const SizedBox(height: 8),
            for (final s in detail.stats)
              Row(
                children: [
                  Expanded(child: Text(statLabel(s.name))),
                  Text('${s.value}'),
                ],
              ),
            Divider(color: ink.withValues(alpha: 0.4)),
            Row(
              children: [
                const Text(
                  'Total',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const Spacer(),
                Text(
                  '${detail.statTotal}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
