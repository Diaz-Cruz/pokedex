import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../../../core/ui/insets.dart';
import '../../../domain/pokemon_detail.dart';
import '../../format/detail_format.dart';

// Las estadísticas base, en barras o en radar. Las barras comparan mejor
// cada valor con su máximo; el radar enseña de un vistazo el perfil del
// Pokémon. Se elige con el selector y arranca en barras.
class StatsSection extends StatefulWidget {
  const StatsSection({super.key, required this.stats, required this.total});

  final List<PokemonStat> stats;
  final int total;

  @override
  State<StatsSection> createState() => _StatsSectionState();
}

class _StatsSectionState extends State<StatsSection> {
  bool _radar = false;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final stats = widget.stats;

    return Column(
      children: [
        // El radar necesita al menos tres ejes para ser una figura.
        if (stats.length >= 3) ...[
          SegmentedButton<bool>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(
                value: false,
                icon: Icon(Icons.bar_chart),
                label: Text('Barras'),
              ),
              ButtonSegment(
                value: true,
                icon: Icon(Icons.hexagon_outlined),
                label: Text('Radar'),
              ),
            ],
            selected: {_radar},
            onSelectionChanged: (selection) =>
                setState(() => _radar = selection.single),
          ),
          const SizedBox(height: Insets.m),
        ],
        if (_radar)
          Padding(
            padding: const EdgeInsets.only(top: Insets.m),
            child: _Radar(stats: stats),
          )
        else
          _Bars(stats: stats),
        const Divider(height: 24),
        Row(
          children: [
            Text('Total', style: text.titleMedium),
            const Spacer(),
            Text('${widget.total}', style: text.titleLarge),
          ],
        ),
      ],
    );
  }
}

class _Bars extends StatelessWidget {
  const _Bars({required this.stats});

  final List<PokemonStat> stats;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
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
                  Expanded(
                    flex: 2,
                    child: Text(
                      statLabel(s.name),
                      style: TextStyle(color: scheme.onSurfaceVariant),
                    ),
                  ),
                  Expanded(
                    flex: 3,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: s.ratio,
                        minHeight: 10,
                      ),
                    ),
                  ),
                  // Ancho proporcional y texto a la derecha: todas las barras
                  // miden lo mismo aunque el valor tenga dos o tres cifras.
                  Expanded(
                    flex: 2,
                    child: Text(
                      statValueText(s),
                      textAlign: TextAlign.end,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _Radar extends StatelessWidget {
  const _Radar({required this.stats});

  final List<PokemonStat> stats;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    // Conjunto invisible que fija la escala: sin él, el gráfico se ajusta al
    // mayor y al menor valor de cada Pokémon y dos radares no se podrían
    // comparar. Con él, el borde es siempre 255 y el centro, 0.
    RadarDataSet scale(double value) => RadarDataSet(
      dataEntries: [for (final _ in stats) RadarEntry(value: value)],
      fillColor: Colors.transparent,
      borderColor: Colors.transparent,
      borderWidth: 0,
      entryRadius: 0,
    );

    // Para el lector de pantalla el dibujo es una frase con los valores. A
    // la vista, cada eje lleva su número: el dato no depende de la figura.
    return Semantics(
      label:
          'Gráfico radar. '
          '${[for (final s in stats) '${statLabel(s.name)} ${s.value}'].join(', ')}',
      child: ExcludeSemantics(
        child: SizedBox(
          height: 280,
          child: RadarChart(
            RadarChartData(
              radarShape: RadarShape.polygon,
              radarBackgroundColor: Colors.transparent,
              radarBorderData: BorderSide(color: scheme.outlineVariant),
              gridBorderData: BorderSide(color: scheme.outlineVariant),
              tickBorderData: BorderSide(color: scheme.outlineVariant),
              tickCount: 3,
              ticksTextStyle: const TextStyle(
                color: Colors.transparent,
                fontSize: 1,
              ),
              titlePositionPercentageOffset: 0.1,
              titleTextStyle: theme.textTheme.labelMedium?.copyWith(
                color: scheme.onSurface,
              ),
              getTitle: (index, _) => RadarChartTitle(
                text: '${statLabel(stats[index].name)}\n${stats[index].value}',
              ),
              dataSets: [
                scale(PokemonStat.maxValue.toDouble()),
                scale(0),
                RadarDataSet(
                  dataEntries: [
                    for (final s in stats)
                      RadarEntry(value: s.value.toDouble()),
                  ],
                  fillColor: scheme.primary.withValues(alpha: 0.25),
                  borderColor: scheme.primary,
                  borderWidth: 2,
                  entryRadius: 3,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
