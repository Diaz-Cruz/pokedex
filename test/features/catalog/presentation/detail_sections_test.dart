import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/features/catalog/domain/pokemon_detail.dart';
import 'package:pokedex/features/catalog/presentation/widgets/detail/abilities_section.dart';
import 'package:pokedex/features/catalog/presentation/widgets/detail/evolution_section.dart';
import 'package:pokedex/features/catalog/presentation/widgets/detail/matchups_section.dart';
import 'package:pokedex/features/catalog/presentation/widgets/detail/stats_section.dart';

Widget host(Widget child) => MaterialApp(
  home: Scaffold(body: SingleChildScrollView(child: child)),
);

void main() {
  testWidgets('estadísticas: valor, porcentaje y total', (tester) async {
    await tester.pumpWidget(
      host(
        const StatsSection(
          stats: [PokemonStat('hp', 35), PokemonStat('speed', 90)],
          total: 125,
        ),
      ),
    );

    expect(find.text('PS'), findsOneWidget);
    expect(find.text('35 · 14 %'), findsOneWidget);
    expect(find.text('125'), findsOneWidget);
  });

  testWidgets('habilidad oculta marcada con texto', (tester) async {
    await tester.pumpWidget(
      host(
        const AbilitiesSection(
          abilities: [
            PokemonAbility(
              name: 'lightning-rod',
              isHidden: true,
              effect: 'Draws electric moves.',
            ),
          ],
        ),
      ),
    );

    expect(find.text('Lightning Rod'), findsOneWidget);
    expect(find.text('Oculta'), findsOneWidget);
  });

  testWidgets('debilidades agrupadas por multiplicador', (tester) async {
    await tester.pumpWidget(
      host(
        const MatchupsSection(
          matchups: {'rock': 4, 'water': 2, 'ground': 0, 'normal': 1},
        ),
      ),
    );

    expect(find.text('Muy débil (×4)'), findsOneWidget);
    expect(find.text('Inmune (×0)'), findsOneWidget);
    // Los neutros no se muestran.
    expect(find.text('Normal'), findsNothing);
  });

  testWidgets('sin tabla de tipos, las debilidades lo explican', (
    tester,
  ) async {
    await tester.pumpWidget(host(const MatchupsSection(matchups: {})));

    expect(find.textContaining('tabla de tipos'), findsOneWidget);
  });

  testWidgets('cadena de una sola especie: "No evoluciona"', (tester) async {
    await tester.pumpWidget(
      host(
        const EvolutionSection(
          steps: [EvolutionStep(speciesId: 128, name: 'tauros')],
          currentSpeciesId: 128,
        ),
      ),
    );

    expect(find.text('No evoluciona.'), findsOneWidget);
  });

  testWidgets('radar: se elige con el selector y se anuncia con sus valores', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      host(
        const StatsSection(
          stats: [
            PokemonStat('hp', 35),
            PokemonStat('attack', 55),
            PokemonStat('defense', 40),
            PokemonStat('special-attack', 50),
            PokemonStat('special-defense', 50),
            PokemonStat('speed', 90),
          ],
          total: 320,
        ),
      ),
    );
    // Arranca en barras.
    expect(find.byType(LinearProgressIndicator), findsNWidgets(6));

    await tester.tap(find.text('Radar'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(LinearProgressIndicator), findsNothing);
    expect(
      find.bySemanticsLabel(RegExp(r'Gráfico radar\. PS 35, Ataque 55.*90')),
      findsOneWidget,
    );
    // El total sigue a la vista en los dos modos.
    expect(find.text('320'), findsOneWidget);
    semantics.dispose();
  });
}
