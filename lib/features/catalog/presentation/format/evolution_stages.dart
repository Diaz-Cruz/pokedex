import '../../domain/pokemon_detail.dart';

// Agrupa la cadena por etapa: cuántos pasos separan a cada especie de la raíz.
// [[Pichu], [Pikachu], [Raichu]] o [[Eevee], [Vaporeon, Jolteon, ...]].
List<List<EvolutionStep>> evolutionStages(List<EvolutionStep> steps) {
  final byId = {for (final s in steps) s.speciesId: s};

  int depthOf(EvolutionStep step) {
    var depth = 0;
    var current = step;
    // Tope por si una fila alterada apuntara a sí misma como padre.
    while (depth < 10) {
      final parent = byId[current.evolvesFromSpeciesId];
      if (parent == null) break;
      current = parent;
      depth++;
    }
    return depth;
  }

  final stages = <int, List<EvolutionStep>>{};
  for (final s in steps) {
    stages.putIfAbsent(depthOf(s), () => []).add(s);
  }
  final depths = stages.keys.toList()..sort();
  return [for (final d in depths) stages[d]!];
}
