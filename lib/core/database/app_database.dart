import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import '../sync/sync_status.dart';
import 'tables.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    PokemonTable,
    TypeTable,
    PokemonTypeTable,
    FavoriteTable,
    SyncMetadataTable,
    PokemonStatTable,
    AbilityTable,
    PokemonAbilityTable,
    MoveTable,
    PokemonMoveTable,
    EvolutionNodeTable,
    TypeEfficacyTable,
    TriviaResultTable,
    TriviaAnswerTable,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
    : super(executor ?? driftDatabase(name: 'pokedex'));

  @override
  int get schemaVersion => 4;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        await m.addColumn(pokemonTable, pokemonTable.speciesId);
        await m.addColumn(pokemonTable, pokemonTable.isDefault);
        await m.addColumn(pokemonTable, pokemonTable.heightDm);
        await m.addColumn(pokemonTable, pokemonTable.weightHg);
        await m.addColumn(pokemonTable, pokemonTable.shinyUrl);
        await m.addColumn(pokemonTable, pokemonTable.evolutionChainId);
        await m.addColumn(pokemonTable, pokemonTable.eggGroupsJson);
        await m.addColumn(pokemonTable, pokemonTable.gamesJson);

        await m.createTable(pokemonStatTable);
        await m.createTable(abilityTable);
        await m.createTable(pokemonAbilityTable);
        await m.createTable(moveTable);
        await m.createTable(pokemonMoveTable);
        await m.createTable(evolutionNodeTable);
        await m.createTable(typeEfficacyTable);

        await m.createIndex(idxPokemonSpecies);
        await m.createIndex(idxPokemonMovesLookup);
        await m.createIndex(idxEvolutionChain);

        // En la v1 todas las filas son formas por defecto: id == especie.
        await customStatement('UPDATE pokemon SET species_id = id');
      }
      if (from < 3) {
        await m.addColumn(syncMetadataTable, syncMetadataTable.contentHash);
      }
      if (from < 4) {
        await m.createTable(triviaResultTable);
        await m.createTable(triviaAnswerTable);
        await m.createIndex(idxTriviaScore);
      }
    },
    beforeOpen: (details) async {
      // SQLite no aplica las claves foráneas por defecto y el ajuste es
      // por conexión: hay que activarlo cada vez que se abre la base.
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}
