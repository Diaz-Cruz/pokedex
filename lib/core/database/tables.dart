import 'package:drift/drift.dart';

import '../sync/sync_status.dart';

@DataClassName('PokemonRow')
@TableIndex(name: 'idx_pokemon_name', columns: {#name})
@TableIndex(name: 'idx_pokemon_generation', columns: {#generationId})
@TableIndex(name: 'idx_pokemon_bst', columns: {#baseStatTotal})
class PokemonTable extends Table {
  @override
  String get tableName => 'pokemon';

  IntColumn get id => integer()();
  TextColumn get name => text()();
  IntColumn get generationId => integer().nullable()();
  IntColumn get baseStatTotal => integer().nullable()();
  TextColumn get spriteUrl => text().nullable()();
  DateTimeColumn get updatedAt => dateTime()();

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

  @override
  Set<Column> get primaryKey => {resourceKey};
}
