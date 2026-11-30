import 'package:drift/drift.dart';

import '../../../../core/database/app_database.dart';
import '../dto/catalog_page_dto.dart';

String officialArtworkUrl(int id) =>
    'https://raw.githubusercontent.com/PokeAPI/sprites/master/'
    'sprites/pokemon/other/official-artwork/$id.png';

extension PokemonDtoMapper on PokemonDto {
  PokemonTableCompanion toCompanion(DateTime now) => PokemonTableCompanion(
    id: Value(id),
    name: Value(name),
    generationId: Value(generationId),
    baseStatTotal: Value(baseStatTotal),
    spriteUrl: Value(officialArtworkUrl(id)),
    speciesId: Value(id),
    isDefault: const Value(true),
    updatedAt: Value(now),
  );

  List<PokemonTypeTableCompanion> toTypeLinks() => [
    for (final t in types)
      PokemonTypeTableCompanion(
        pokemonId: Value(id),
        typeId: Value(t.typeId),
        slot: Value(t.slot),
      ),
  ];
}

extension TypeSlotDtoMapper on TypeSlotDto {
  TypeTableCompanion toTypeCompanion() =>
      TypeTableCompanion(id: Value(typeId), name: Value(typeName));
}
