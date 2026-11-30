import 'package:equatable/equatable.dart';

class PokemonStat extends Equatable {
  const PokemonStat(this.name, this.value);

  final String name;
  final int value;

  // Máximo de una estadística base en los juegos.
  static const maxValue = 255;

  double get ratio => value / maxValue;

  @override
  List<Object?> get props => [name, value];
}

class PokemonAbility extends Equatable {
  const PokemonAbility({
    required this.name,
    required this.isHidden,
    this.effect,
  });

  final String name;
  final bool isHidden;
  final String? effect;

  @override
  List<Object?> get props => [name, isHidden, effect];
}

class EvolutionStep extends Equatable {
  const EvolutionStep({
    required this.speciesId,
    required this.name,
    this.evolvesFromSpeciesId,
    this.trigger,
    this.minLevel,
    this.item,
    this.minHappiness,
    this.timeOfDay,
  });

  final int speciesId;
  final String name;
  final int? evolvesFromSpeciesId;
  final String? trigger;
  final int? minLevel;
  final String? item;
  final int? minHappiness;
  final String? timeOfDay;

  @override
  List<Object?> get props => [
    speciesId,
    name,
    evolvesFromSpeciesId,
    trigger,
    minLevel,
    item,
    minHappiness,
    timeOfDay,
  ];
}

class PokemonForm extends Equatable {
  const PokemonForm({
    required this.id,
    required this.name,
    required this.isDefault,
  });

  final int id;
  final String name;
  final bool isDefault;

  @override
  List<Object?> get props => [id, name, isDefault];
}

class PokemonMove extends Equatable {
  const PokemonMove({
    required this.name,
    required this.level,
    required this.method,
  });

  final String name;
  final int level;
  final String method;

  @override
  List<Object?> get props => [name, level, method];
}

class PokemonDetail extends Equatable {
  const PokemonDetail({
    required this.id,
    required this.speciesId,
    required this.name,
    required this.types,
    required this.imageUrl,
    required this.shinyImageUrl,
    required this.heightDm,
    required this.weightHg,
    required this.stats,
    required this.abilities,
    required this.eggGroups,
    required this.games,
    required this.evolution,
    required this.forms,
    required this.matchups,
    required this.lastSyncedAt,
  });

  final int id;
  // Número de Pokédex nacional, también en las formas alternativas.
  final int speciesId;
  final String name;
  final List<String> types;
  final String? imageUrl;
  final String? shinyImageUrl;
  final int heightDm;
  final int weightHg;
  final List<PokemonStat> stats;
  final List<PokemonAbility> abilities;
  final List<String> eggGroups;
  final List<String> games;
  final List<EvolutionStep> evolution;
  final List<PokemonForm> forms;
  // Tipo atacante → multiplicador de daño recibido.
  final Map<String, double> matchups;
  final DateTime? lastSyncedAt;

  int get statTotal => stats.fold(0, (sum, s) => sum + s.value);
  double get heightM => heightDm / 10;
  double get weightKg => weightHg / 10;

  @override
  List<Object?> get props => [
    id,
    speciesId,
    name,
    types,
    imageUrl,
    shinyImageUrl,
    heightDm,
    weightHg,
    stats,
    abilities,
    eggGroups,
    games,
    evolution,
    forms,
    matchups,
    lastSyncedAt,
  ];
}
