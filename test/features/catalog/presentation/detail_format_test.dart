import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/features/catalog/domain/pokemon_detail.dart';
import 'package:pokedex/features/catalog/presentation/format/detail_format.dart';
import 'package:pokedex/features/catalog/presentation/format/evolution_stages.dart';

void main() {
  test('summarize corta en 150 sin partir palabras', () {
    final long = List.filled(60, 'palabra').join(' ');
    final s = summarize(long);

    expect(s.length, lessThanOrEqualTo(150));
    expect(s, endsWith('palabra…'));
  });

  test('summarize deja intacto un texto corto', () {
    expect(summarize('Draws  electric\nmoves.'), 'Draws electric moves.');
  });

  test('estadística: valor y porcentaje respecto a 255', () {
    expect(statValueText(const PokemonStat('attack', 55)), '55 · 22 %');
    expect(statLabel('special-attack'), 'At. esp.');
  });

  test('los cinco triggers de RF-DET-04', () {
    expect(
      evolutionTriggerText(
        const EvolutionStep(
          speciesId: 2,
          name: 'ivysaur',
          trigger: 'level-up',
          minLevel: 16,
        ),
      ),
      'Nivel 16',
    );
    expect(
      evolutionTriggerText(
        const EvolutionStep(
          speciesId: 26,
          name: 'raichu',
          trigger: 'use-item',
          item: 'thunder-stone',
        ),
      ),
      'Usar Thunder Stone',
    );
    expect(
      evolutionTriggerText(
        const EvolutionStep(speciesId: 65, name: 'alakazam', trigger: 'trade'),
      ),
      'Intercambio',
    );
    expect(
      evolutionTriggerText(
        const EvolutionStep(
          speciesId: 196,
          name: 'espeon',
          trigger: 'level-up',
          minHappiness: 160,
          timeOfDay: 'day',
        ),
      ),
      'Amistad (de día)',
    );
  });

  test('la raíz no tiene trigger y uno desconocido sale con su nombre', () {
    expect(
      evolutionTriggerText(const EvolutionStep(speciesId: 172, name: 'pichu')),
      '',
    );
    expect(
      evolutionTriggerText(
        const EvolutionStep(speciesId: 292, name: 'shedinja', trigger: 'shed'),
      ),
      'Shed',
    );
  });

  test('Eevee: una raíz y una etapa con todas sus ramas', () {
    final stages = evolutionStages(const [
      EvolutionStep(speciesId: 133, name: 'eevee'),
      EvolutionStep(
        speciesId: 134,
        name: 'vaporeon',
        evolvesFromSpeciesId: 133,
      ),
      EvolutionStep(speciesId: 135, name: 'jolteon', evolvesFromSpeciesId: 133),
      EvolutionStep(speciesId: 136, name: 'flareon', evolvesFromSpeciesId: 133),
    ]);

    expect(stages.map((s) => s.length), [1, 3]);
  });

  test('Pichu, Pikachu, Raichu: tres etapas en línea', () {
    final stages = evolutionStages(const [
      EvolutionStep(speciesId: 172, name: 'pichu'),
      EvolutionStep(speciesId: 25, name: 'pikachu', evolvesFromSpeciesId: 172),
      EvolutionStep(speciesId: 26, name: 'raichu', evolvesFromSpeciesId: 25),
    ]);

    expect(stages.map((s) => s.single.name), ['pichu', 'pikachu', 'raichu']);
  });

  test('una fila que apunta a sí misma no cuelga el cálculo', () {
    final stages = evolutionStages(const [
      EvolutionStep(speciesId: 1, name: 'roto', evolvesFromSpeciesId: 1),
    ]);

    expect(stages, hasLength(1));
  });
}
