import 'dart:convert';

import 'catalog_page_dto.dart';

class PokemonDetailDto {
  const PokemonDetailDto({
    required this.id,
    required this.name,
    required this.speciesId,
    required this.generationId,
    required this.isDefault,
    required this.heightDm,
    required this.weightHg,
    required this.artworkUrl,
    required this.shinyUrl,
    required this.types,
    required this.stats,
    required this.abilities,
    required this.moves,
    required this.eggGroups,
    required this.games,
    required this.evolutionChainId,
    required this.evolutionNodes,
    required this.forms,
  });

  final int id;
  final String name;
  final int speciesId;
  final int? generationId;
  final bool isDefault;
  final int heightDm;
  final int weightHg;
  final String? artworkUrl;
  final String? shinyUrl;
  final List<TypeSlotDto> types;
  final Map<String, int> stats;
  final List<AbilitySlotDto> abilities;
  final List<MoveLearnDto> moves;
  final List<String> eggGroups;
  final List<String> games;
  final int? evolutionChainId;
  final List<EvolutionNodeDto> evolutionNodes;
  final List<FormDto> forms;

  int get baseStatTotal => stats.values.fold(0, (sum, v) => sum + v);

  factory PokemonDetailDto.fromResponse(Map<String, dynamic> data) {
    final list = data['pokemon'] as List<dynamic>;
    if (list.isEmpty) throw const FormatException('el Pokémon no existe');
    final json = list.single as Map<String, dynamic>;
    final id = json['id'] as int;
    final species = json['pokemonspecy'] as Map<String, dynamic>;
    final chain = species['evolutionchain'] as Map<String, dynamic>?;
    final chainId = species['evolution_chain_id'] as int?;
    final sprites = _decodeSprites(json['pokemonsprites'] as List<dynamic>);

    final stats = <String, int>{
      for (final s in json['pokemonstats'] as List<dynamic>)
        ((s as Map<String, dynamic>)['stat'] as Map<String, dynamic>)['name']
                as String:
            s['base_stat'] as int,
    };
    final types = [
      for (final t in json['pokemontypes'] as List<dynamic>)
        TypeSlotDto.fromJson(t as Map<String, dynamic>),
    ];

    if (stats.length != 6) {
      throw FormatException('#$id: ${stats.length} estadísticas');
    }
    if (types.isEmpty || types.length > 2) {
      throw FormatException('#$id: ${types.length} tipos');
    }

    return PokemonDetailDto(
      id: id,
      name: json['name'] as String,
      speciesId: species['id'] as int,
      generationId: species['generation_id'] as int?,
      isDefault: json['is_default'] as bool,
      heightDm: json['height'] as int,
      weightHg: json['weight'] as int,
      artworkUrl: _imageUrl(sprites, shiny: false),
      shinyUrl: _imageUrl(sprites, shiny: true),
      types: types,
      stats: stats,
      abilities: [
        for (final a in json['pokemonabilities'] as List<dynamic>)
          AbilitySlotDto.fromJson(a as Map<String, dynamic>),
      ],
      moves: [
        for (final m in json['pokemonmoves'] as List<dynamic>)
          MoveLearnDto.fromJson(m as Map<String, dynamic>),
      ],
      eggGroups: [
        for (final g in species['pokemonegggroups'] as List<dynamic>)
          ((g as Map<String, dynamic>)['egggroup']
                  as Map<String, dynamic>)['name']
              as String,
      ],
      // Un juego puede repetirse en los índices: el conjunto lo deja una vez.
      games: {
        for (final g in json['pokemongameindices'] as List<dynamic>)
          ((g as Map<String, dynamic>)['version']
                  as Map<String, dynamic>)['name']
              as String,
      }.toList(),
      evolutionChainId: chainId,
      evolutionNodes: chain == null || chainId == null
          ? const []
          : [
              for (final s in chain['pokemonspecies'] as List<dynamic>)
                EvolutionNodeDto.fromJson(s as Map<String, dynamic>, chainId),
            ],
      forms: [
        for (final f in species['pokemons'] as List<dynamic>)
          FormDto.fromJson(f as Map<String, dynamic>),
      ],
    );
  }
}

// El campo sprites puede llegar como objeto JSON o como texto con JSON.
Map<String, dynamic> _decodeSprites(List<dynamic> rows) {
  if (rows.isEmpty) return const {};
  final raw = (rows.first as Map<String, dynamic>)['sprites'];
  return switch (raw) {
    final String text => jsonDecode(text) as Map<String, dynamic>,
    final Map<String, dynamic> map => map,
    _ => const {},
  };
}

// Artwork oficial; si falta, el sprite normal.
String? _imageUrl(Map<String, dynamic> sprites, {required bool shiny}) {
  final key = shiny ? 'front_shiny' : 'front_default';
  final other = sprites['other'] as Map<String, dynamic>?;
  final official = other?['official-artwork'] as Map<String, dynamic>?;
  final url = official?[key] as String? ?? sprites[key] as String?;
  if (url == null) return null;
  // Algunas filas guardan rutas relativas del repositorio de sprites.
  return url.startsWith('/media/')
      ? url.replaceFirst(
          '/media/',
          'https://raw.githubusercontent.com/PokeAPI/sprites/master/',
        )
      : url;
}

class AbilitySlotDto {
  const AbilitySlotDto({
    required this.abilityId,
    required this.name,
    required this.slot,
    required this.isHidden,
    this.shortEffect,
  });

  final int abilityId;
  final String name;
  final int slot;
  final bool isHidden;
  final String? shortEffect;

  factory AbilitySlotDto.fromJson(Map<String, dynamic> json) {
    final ability = json['ability'] as Map<String, dynamic>;
    final effects = ability['abilityeffecttexts'] as List<dynamic>;
    return AbilitySlotDto(
      abilityId: ability['id'] as int,
      name: ability['name'] as String,
      slot: json['slot'] as int,
      isHidden: json['is_hidden'] as bool,
      shortEffect: effects.isEmpty
          ? null
          : (effects.first as Map<String, dynamic>)['short_effect'] as String?,
    );
  }
}

class MoveLearnDto {
  const MoveLearnDto({
    required this.moveId,
    required this.moveName,
    required this.method,
    required this.versionGroup,
    required this.versionGroupId,
    required this.level,
  });

  final int moveId;
  final String moveName;
  final String method;
  final String versionGroup;
  final int versionGroupId;
  final int level;

  factory MoveLearnDto.fromJson(Map<String, dynamic> json) {
    final move = json['move'] as Map<String, dynamic>;
    final versionGroup = json['versiongroup'] as Map<String, dynamic>;
    return MoveLearnDto(
      moveId: move['id'] as int,
      moveName: move['name'] as String,
      method:
          (json['movelearnmethod'] as Map<String, dynamic>)['name'] as String,
      versionGroup: versionGroup['name'] as String,
      versionGroupId: versionGroup['id'] as int,
      level: json['level'] as int,
    );
  }
}

class EvolutionNodeDto {
  const EvolutionNodeDto({
    required this.speciesId,
    required this.chainId,
    required this.name,
    this.evolvesFromSpeciesId,
    this.trigger,
    this.minLevel,
    this.item,
    this.minHappiness,
    this.timeOfDay,
  });

  final int speciesId;
  final int chainId;
  final String name;
  final int? evolvesFromSpeciesId;
  final String? trigger;
  final int? minLevel;
  final String? item;
  final int? minHappiness;
  final String? timeOfDay;

  // Se toma la primera forma de evolucionar: el trigger principal.
  factory EvolutionNodeDto.fromJson(Map<String, dynamic> json, int chainId) {
    final evolutions = json['pokemonevolutions'] as List<dynamic>;
    final first = evolutions.isEmpty
        ? null
        : evolutions.first as Map<String, dynamic>;
    final timeOfDay = first?['time_of_day'] as String?;
    return EvolutionNodeDto(
      speciesId: json['id'] as int,
      chainId: chainId,
      name: json['name'] as String,
      evolvesFromSpeciesId: json['evolves_from_species_id'] as int?,
      trigger:
          (first?['evolutiontrigger'] as Map<String, dynamic>?)?['name']
              as String?,
      minLevel: first?['min_level'] as int?,
      item: (first?['item'] as Map<String, dynamic>?)?['name'] as String?,
      minHappiness: first?['min_happiness'] as int?,
      // PokeAPI usa "" para "sin restricción horaria".
      timeOfDay: (timeOfDay == null || timeOfDay.isEmpty) ? null : timeOfDay,
    );
  }
}

class FormDto {
  const FormDto({
    required this.id,
    required this.name,
    required this.isDefault,
  });

  final int id;
  final String name;
  final bool isDefault;

  factory FormDto.fromJson(Map<String, dynamic> json) => FormDto(
    id: json['id'] as int,
    name: json['name'] as String,
    isDefault: json['is_default'] as bool,
  );
}

class TypeEfficacyDto {
  const TypeEfficacyDto(
    this.attackingTypeId,
    this.defendingTypeId,
    this.factor,
  );

  final int attackingTypeId;
  final int defendingTypeId;
  final int factor;

  static List<TypeEfficacyDto> listFromResponse(Map<String, dynamic> data) {
    final rows = data['typeefficacy'] as List<dynamic>;
    if (rows.isEmpty) throw const FormatException('tabla de eficacia vacía');
    return [
      for (final r in rows.cast<Map<String, dynamic>>())
        TypeEfficacyDto(
          r['damage_type_id'] as int,
          r['target_type_id'] as int,
          r['damage_factor'] as int,
        ),
    ];
  }
}
