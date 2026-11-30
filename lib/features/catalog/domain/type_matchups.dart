// Multiplicador de daño que recibe un Pokémon de cada tipo atacante.
// Los factores vienen como porcentaje (0, 50, 100, 200), igual que en PokeAPI.
// Un par ausente se toma como 100: daño neutro.
Map<int, double> defensiveMultipliers({
  required List<int> defendingTypeIds,
  required Iterable<int> attackingTypeIds,
  required Map<(int, int), int> factors,
}) {
  return {
    for (final attacker in attackingTypeIds)
      attacker: defendingTypeIds.fold<double>(
        1,
        (multiplier, defender) =>
            multiplier * (factors[(attacker, defender)] ?? 100) / 100,
      ),
  };
}
