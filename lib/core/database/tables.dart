import 'package:drift/drift.dart';

import '../sync/sync_status.dart';

@DataClassName('PokemonRow')
@TableIndex(name: 'idx_pokemon_name', columns: {#name})
@TableIndex(name: 'idx_pokemon_generation', columns: {#generationId})
@TableIndex(name: 'idx_pokemon_bst', columns: {#baseStatTotal})
@TableIndex(name: 'idx_pokemon_species', columns: {#speciesId})
class PokemonTable extends Table {
  @override
  String get tableName => 'pokemon';

  IntColumn get id => integer()();
  TextColumn get name => text()();
  IntColumn get generationId => integer().nullable()();
  IntColumn get baseStatTotal => integer().nullable()();
  TextColumn get spriteUrl => text().nullable()();
  DateTimeColumn get updatedAt => dateTime()();

  // v2: detalle. Altura en decímetros y peso en hectogramos, como la API.
  IntColumn get speciesId => integer().nullable()();
  BoolColumn get isDefault => boolean().withDefault(const Constant(true))();
  IntColumn get heightDm => integer().nullable()();
  IntColumn get weightHg => integer().nullable()();
  TextColumn get shinyUrl => text().nullable()();
  IntColumn get evolutionChainId => integer().nullable()();
  TextColumn get eggGroupsJson => text().nullable()();
  TextColumn get gamesJson => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('TypeRow')
class TypeTable extends Table {
  @override
  String get tableName => 'types';

  IntColumn get id => integer()();
  TextColumn get name => text().unique()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('PokemonTypeRow')
@TableIndex(name: 'idx_pokemon_types_type', columns: {#typeId})
class PokemonTypeTable extends Table {
  @override
  String get tableName => 'pokemon_types';

  IntColumn get pokemonId => integer().references(PokemonTable, #id)();
  IntColumn get typeId => integer().references(TypeTable, #id)();
  IntColumn get slot => integer()();

  @override
  Set<Column> get primaryKey => {pokemonId, typeId};
}

@DataClassName('FavoriteRow')
class FavoriteTable extends Table {
  @override
  String get tableName => 'favorites';

  IntColumn get pokemonId => integer().references(PokemonTable, #id)();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {pokemonId};
}

@DataClassName('SyncMetadataRow')
class SyncMetadataTable extends Table {
  @override
  String get tableName => 'sync_metadata';

  TextColumn get resourceKey => text()();
  TextColumn get status => textEnum<SyncStatus>()();
  IntColumn get nextOffset => integer().withDefault(const Constant(0))();
  IntColumn get remoteTotal => integer().nullable()();
  DateTimeColumn get lastSuccessAt => dateTime().nullable()();
  // Huella del contenido la última vez que se verificó contra PokeAPI.
  TextColumn get contentHash => text().nullable()();

  @override
  Set<Column> get primaryKey => {resourceKey};
}

@DataClassName('PokemonStatRow')
class PokemonStatTable extends Table {
  @override
  String get tableName => 'pokemon_stats';

  IntColumn get pokemonId => integer().references(PokemonTable, #id)();
  TextColumn get statName => text()();
  IntColumn get baseStat => integer()();

  @override
  Set<Column> get primaryKey => {pokemonId, statName};
}

@DataClassName('AbilityRow')
class AbilityTable extends Table {
  @override
  String get tableName => 'abilities';

  IntColumn get id => integer()();
  TextColumn get name => text()();
  TextColumn get effectSummary => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('PokemonAbilityRow')
class PokemonAbilityTable extends Table {
  @override
  String get tableName => 'pokemon_abilities';

  IntColumn get pokemonId => integer().references(PokemonTable, #id)();
  IntColumn get abilityId => integer().references(AbilityTable, #id)();
  IntColumn get slot => integer()();
  BoolColumn get isHidden => boolean()();

  @override
  Set<Column> get primaryKey => {pokemonId, abilityId};
}

@DataClassName('MoveRow')
class MoveTable extends Table {
  @override
  String get tableName => 'moves';

  IntColumn get id => integer()();
  TextColumn get name => text()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('PokemonMoveRow')
@TableIndex(
  name: 'idx_pokemon_moves_lookup',
  columns: {#pokemonId, #versionGroup, #learnMethod},
)
class PokemonMoveTable extends Table {
  @override
  String get tableName => 'pokemon_moves';

  IntColumn get pokemonId => integer().references(PokemonTable, #id)();
  IntColumn get moveId => integer().references(MoveTable, #id)();
  TextColumn get versionGroup => text()();
  // Sigue el orden de salida de los juegos.
  IntColumn get versionGroupId => integer()();
  TextColumn get learnMethod => text()();
  // 0 si no se aprende por nivel.
  IntColumn get level => integer()();

  @override
  Set<Column> get primaryKey => {
    pokemonId,
    moveId,
    versionGroup,
    learnMethod,
    level,
  };
}

@DataClassName('EvolutionNodeRow')
@TableIndex(name: 'idx_evolution_chain', columns: {#chainId})
class EvolutionNodeTable extends Table {
  @override
  String get tableName => 'evolution_nodes';

  IntColumn get speciesId => integer()();
  IntColumn get chainId => integer()();
  TextColumn get name => text()();
  IntColumn get evolvesFromSpeciesId => integer().nullable()();
  TextColumn get trigger => text().nullable()();
  IntColumn get minLevel => integer().nullable()();
  TextColumn get item => text().nullable()();
  IntColumn get minHappiness => integer().nullable()();
  TextColumn get timeOfDay => text().nullable()();

  @override
  Set<Column> get primaryKey => {speciesId};
}

// Sin FK hacia types: puede descargarse antes que el catálogo.
@DataClassName('TypeEfficacyRow')
class TypeEfficacyTable extends Table {
  @override
  String get tableName => 'type_efficacy';

  IntColumn get attackingTypeId => integer()();
  IntColumn get defendingTypeId => integer()();
  // Porcentaje: 0, 50, 100 o 200.
  IntColumn get factor => integer()();

  @override
  Set<Column> get primaryKey => {attackingTypeId, defendingTypeId};
}

// Datos del usuario: la partida solo existe en el teléfono, así que el id lo
// crea el teléfono.
@DataClassName('TriviaResultRow')
@TableIndex(name: 'idx_trivia_score', columns: {#score})
class TriviaResultTable extends Table {
  @override
  String get tableName => 'trivia_results';

  IntColumn get id => integer().autoIncrement()();
  IntColumn get score => integer()();
  IntColumn get correctAnswers => integer()();
  IntColumn get totalQuestions => integer()();
  DateTimeColumn get playedAt => dateTime()();
}

@DataClassName('TriviaAnswerRow')
class TriviaAnswerTable extends Table {
  @override
  String get tableName => 'trivia_answers';

  IntColumn get id => integer().autoIncrement()();
  IntColumn get triviaResultId =>
      integer().references(TriviaResultTable, #id)();
  IntColumn get pokemonId => integer().references(PokemonTable, #id)();
  BoolColumn get correct => boolean()();
}
