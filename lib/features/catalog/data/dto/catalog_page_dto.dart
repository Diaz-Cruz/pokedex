class CatalogPageDto {
  const CatalogPageDto({required this.pokemon, required this.total});

  final List<PokemonDto> pokemon;
  final int total;

  factory CatalogPageDto.fromJson(Map<String, dynamic> json) {
    final list = json['pokemon'] as List<dynamic>;
    final aggregate =
        (json['pokemon_aggregate'] as Map<String, dynamic>)['aggregate']
            as Map<String, dynamic>;
    return CatalogPageDto(
      pokemon: list
          .map((e) => PokemonDto.fromJson(e as Map<String, dynamic>))
          .toList(),
      total: aggregate['count'] as int,
    );
  }
}

class PokemonDto {
  const PokemonDto({
    required this.id,
    required this.name,
    required this.generationId,
    required this.baseStatTotal,
    required this.types,
  });

  final int id;
  final String name;
  final int? generationId;
  final int baseStatTotal;
  final List<TypeSlotDto> types;

  factory PokemonDto.fromJson(Map<String, dynamic> json) {
    final id = json['id'] as int;
    final name = json['name'] as String;
    final species = json['pokemonspecy'] as Map<String, dynamic>?;
    final stats = (json['pokemonstats'] as List<dynamic>).map(
      (s) => (s as Map<String, dynamic>)['base_stat'] as int,
    );
    final types = (json['pokemontypes'] as List<dynamic>)
        .map((t) => TypeSlotDto.fromJson(t as Map<String, dynamic>))
        .toList();

    if (id <= 0) throw FormatException('id inválido: $id');
    if (name.isEmpty) throw FormatException('nombre vacío en #$id');
    if (types.isEmpty || types.length > 2) {
      throw FormatException('#$id tiene ${types.length} tipos');
    }

    return PokemonDto(
      id: id,
      name: name,
      generationId: species?['generation_id'] as int?,
      baseStatTotal: stats.fold(0, (sum, value) => sum + value),
      types: types,
    );
  }
}

class TypeSlotDto {
  const TypeSlotDto({
    required this.slot,
    required this.typeId,
    required this.typeName,
  });

  final int slot;
  final int typeId;
  final String typeName;

  factory TypeSlotDto.fromJson(Map<String, dynamic> json) {
    final type = json['type'] as Map<String, dynamic>;
    return TypeSlotDto(
      slot: json['slot'] as int,
      typeId: type['id'] as int,
      typeName: type['name'] as String,
    );
  }
}
