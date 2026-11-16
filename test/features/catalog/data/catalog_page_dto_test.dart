import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/features/catalog/data/dto/catalog_page_dto.dart';

Map<String, dynamic> loadFixture() =>
    jsonDecode(File('test/fixtures/catalog_page.json').readAsStringSync())
        as Map<String, dynamic>;

void main() {
  test('parsea una página válida', () {
    final page = CatalogPageDto.fromJson(loadFixture());

    expect(page.total, 1025);
    expect(page.pokemon, hasLength(2));
    expect(page.pokemon.first.baseStatTotal, 318);
    expect(page.pokemon.last.types.map((t) => t.typeName), ['fire', 'flying']);
  });

  test('un Pokémon sin tipos invalida toda la página', () {
    final json = loadFixture();
    final charizard =
        (json['pokemon'] as List<dynamic>)[1] as Map<String, dynamic>;
    charizard['pokemontypes'] = <dynamic>[];

    expect(() => CatalogPageDto.fromJson(json), throwsFormatException);
  });

  test('un campo con tipo incorrecto lanza TypeError', () {
    final json = loadFixture();
    final bulbasaur =
        (json['pokemon'] as List<dynamic>)[0] as Map<String, dynamic>;
    bulbasaur['id'] = 'uno';

    expect(() => CatalogPageDto.fromJson(json), throwsA(isA<TypeError>()));
  });
}
