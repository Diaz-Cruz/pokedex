import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/features/catalog/domain/type_matchups.dart';

// Ids de PokeAPI: flying 3, ground 5, rock 6, fire 10, water 11, grass 12,
// electric 13.
const factors = <(int, int), int>{
  (6, 10): 200,
  (6, 3): 200,
  (5, 10): 200,
  (5, 3): 0,
  (11, 10): 200,
  (12, 10): 50,
  (12, 3): 50,
  (13, 3): 200,
};

void main() {
  test('Charizard (fuego/volador): los dos factores se multiplican', () {
    final m = defensiveMultipliers(
      defendingTypeIds: [10, 3],
      attackingTypeIds: [6, 5, 11, 12, 13],
      factors: factors,
    );

    expect(m[6], 4);
    expect(m[5], 0);
    expect(m[11], 2);
    expect(m[12], 0.25);
    expect(m[13], 2);
  });

  test('un par sin dato se toma como neutro', () {
    final m = defensiveMultipliers(
      defendingTypeIds: [13],
      attackingTypeIds: [11],
      factors: factors,
    );

    expect(m[11], 1);
  });
}
