import 'dart:convert';

import '../../domain/pokemon_detail.dart';
import '../../domain/type_matchups.dart';
import '../datasources/detail_local_data_source.dart';

const _statOrder = [
  'hp',
  'attack',
  'defense',
  'special-attack',
  'special-defense',
  'speed',
];

List<String> _decodeList(String? json) => json == null
    ? const []
    : (jsonDecode(json) as List<dynamic>).cast<String>();

extension PokemonDetailRowsMapper on PokemonDetailRows {
  PokemonDetail toEntity(Map<int, String> typeNames) {
    final multipliers = defensiveMultipliers(
      defendingTypeIds: [for (final t in types) t.id],
      attackingTypeIds: {for (final e in efficacy) e.attackingTypeId},
      factors: {
        for (final e in efficacy)
          (e.attackingTypeId, e.defendingTypeId): e.factor,
      },
    );

    return PokemonDetail(
      id: pokemon.id,
      speciesId: pokemon.speciesId ?? pokemon.id,
      name: pokemon.name,
      types: [for (final t in types) t.name],
      imageUrl: pokemon.spriteUrl,
      shinyImageUrl: pokemon.shinyUrl,
      heightDm: pokemon.heightDm!,
      weightHg: pokemon.weightHg ?? 0,
      stats: [
        for (final name in _statOrder)
          for (final s in stats)
            if (s.statName == name) PokemonStat(name, s.baseStat),
      ],
      abilities: [
        for (final a in abilities)
          PokemonAbility(
            name: a.ability.name,
            isHidden: a.link.isHidden,
            effect: a.ability.effectSummary,
          ),
      ],
      eggGroups: _decodeList(pokemon.eggGroupsJson),
      games: _decodeList(pokemon.gamesJson),
      evolution: [
        for (final n in evolution)
          EvolutionStep(
            speciesId: n.speciesId,
            name: n.name,
            evolvesFromSpeciesId: n.evolvesFromSpeciesId,
            trigger: n.trigger,
            minLevel: n.minLevel,
            item: n.item,
            minHappiness: n.minHappiness,
            timeOfDay: n.timeOfDay,
          ),
      ],
      forms: [
        for (final f in forms)
          PokemonForm(id: f.id, name: f.name, isDefault: f.isDefault),
      ],
      // Un tipo cuyo nombre aún no está en la base se omite.
      matchups: {
        for (final e in multipliers.entries) ?typeNames[e.key]: e.value,
      },
      lastSyncedAt: meta?.lastSuccessAt,
    );
  }
}
