import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/features/catalog/data/dto/pokemon_detail_dto.dart';

void main() {
  final data =
      jsonDecode(File('test/fixtures/pikachu_detail.json').readAsStringSync())
          as Map<String, dynamic>;
  final json = data['data'] as Map<String, dynamic>? ?? data;

  test('Pikachu se parsea completo', () {
    final d = PokemonDetailDto.fromResponse(json);

    expect(d.stats, hasLength(6));
    expect(d.baseStatTotal, 320);
    expect(d.types.map((t) => t.typeName), ['electric']);
    expect(
      d.evolutionNodes.map((n) => n.speciesId),
      containsAll([172, 25, 26]),
    );
    expect(d.forms.map((f) => f.id), contains(25));
    expect(d.artworkUrl, startsWith('https://'));
    expect(d.moves, isNotEmpty);
  });

  test('un id que no existe es un dato inválido', () {
    expect(
      () => PokemonDetailDto.fromResponse({'pokemon': <dynamic>[]}),
      throwsFormatException,
    );
  });
}
