import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/core/database/app_database.dart';
import 'package:pokedex/core/error/failure.dart';
import 'package:pokedex/features/catalog/domain/catalog_query.dart';
import 'package:pokedex/features/catalog/data/datasources/catalog_local_data_source.dart';
import 'package:pokedex/features/catalog/data/datasources/detail_local_data_source.dart';
import 'package:pokedex/features/catalog/data/catalog_sync_service.dart';
import 'package:pokedex/features/catalog/data/detail_sync_service.dart';
import 'package:pokedex/features/catalog/data/integrity_service.dart';
import 'package:pokedex/features/catalog/data/dto/pokemon_detail_dto.dart';
import 'package:pokedex/features/catalog/data/pokemon_detail_repository_impl.dart';

import '../../../helpers/detail_fakes.dart';
import '../../../helpers/fakes.dart';

void main() {
  late AppDatabase db;
  late FakeDetailRemote remote;
  late PokemonDetailRepositoryImpl repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    remote = FakeDetailRemote();
    final local = DetailLocalDataSource(db);
    final sync = DetailSyncService(
      remote,
      local,
      now: () => DateTime(2026, 1, 1),
    );
    final catalogLocal = CatalogLocalDataSource(db);
    repo = PokemonDetailRepositoryImpl(
      local,
      sync,
      IntegrityService(
        catalogLocal,
        local,
        CatalogSyncService(FakeRemote([]), catalogLocal),
        sync,
      ),
    );
  });
  tearDown(() => db.close());

  Future<int> count(TableInfo<Table, dynamic> t) async =>
      (await db.select(t).get()).length;

  test(
    'dos syncs forzados no duplican nada, ni el movimiento repetido',
    () async {
      await repo.refreshDetail(25, force: true);
      await repo.refreshDetail(25, force: true);

      expect(await count(db.pokemonStatTable), 6);
      expect(await count(db.pokemonMoveTable), 1);
      expect(await count(db.pokemonAbilityTable), 1);
      expect(await count(db.evolutionNodeTable), 1);
    },
  );

  test('el detalle se lee de la base, con debilidades calculadas', () async {
    await repo.refreshDetail(25);
    final detail = await repo.watchDetail(25).firstWhere((d) => d != null);

    expect(detail!.statTotal, 320);
    // El catálogo aún no trajo ese tipo: se omite.
    expect(detail.matchups['ground'], isNull);
  });

  test(
    'las debilidades usan el nombre del tipo cuando ya está en la base',
    () async {
      await db.batch(
        (b) => b.insertAll(db.typeTable, [
          const TypeTableCompanion(id: Value(5), name: Value('ground')),
          const TypeTableCompanion(id: Value(3), name: Value('flying')),
        ]),
      );
      await repo.refreshDetail(25);
      final detail = await repo.watchDetail(25).firstWhere((d) => d != null);

      expect(detail!.matchups, {'ground': 2.0, 'flying': 0.5});
    },
  );

  test(
    'dos aperturas simultáneas del mismo Pokémon piden una sola vez',
    () async {
      await Future.wait([repo.refreshDetail(25), repo.refreshDetail(25)]);

      expect(remote.detailCalls, 1);
    },
  );

  test('con datos vigentes no se pide nada', () async {
    await repo.refreshDetail(25);
    await repo.refreshDetail(25);

    expect(remote.detailCalls, 1);
  });

  test('un fallo conserva el detalle anterior (OF-04)', () async {
    await repo.refreshDetail(25);
    remote.fail = true;

    await expectLater(
      repo.refreshDetail(25, force: true),
      throwsA(isA<NetworkFailure>()),
    );
    expect(await repo.watchDetail(25).first, isNotNull);
  });

  test('las formas alternativas no aparecen en el catálogo', () async {
    remote.build = (id) => detailDto(
      id,
      forms: const [
        FormDto(id: 25, name: 'pikachu', isDefault: true),
        FormDto(id: 10080, name: 'pikachu-rock-star', isDefault: false),
      ],
    );
    await repo.refreshDetail(25);

    final catalog = await CatalogLocalDataSource(
      db,
    ).watchCatalog(const CatalogQuery()).first;
    expect(catalog.map((e) => e.pokemon.id), [25]);
    // La forma sí está en la tabla.
    expect(await count(db.pokemonTable), 2);
  });

  test('el sync del detalle no toca los favoritos', () async {
    await repo.refreshDetail(25);
    await db
        .into(db.favoriteTable)
        .insert(
          FavoriteTableCompanion(
            pokemonId: const Value(25),
            createdAt: Value(DateTime(2026, 1, 1)),
          ),
        );

    await repo.refreshDetail(25, force: true);

    expect(await count(db.favoriteTable), 1);
  });

  test('los movimientos se filtran por versión y método en SQL', () async {
    remote.build = (id) => PokemonDetailDto(
      id: id,
      name: 'pokemon-$id',
      speciesId: id,
      generationId: 1,
      isDefault: true,
      heightDm: 4,
      weightHg: 60,
      artworkUrl: null,
      shinyUrl: null,
      types: detailDto(id).types,
      stats: detailDto(id).stats,
      abilities: const [],
      moves: const [
        MoveLearnDto(
          moveId: 85,
          moveName: 'thunderbolt',
          method: 'level-up',
          versionGroup: 'red-blue',
          versionGroupId: 1,
          level: 26,
        ),
        MoveLearnDto(
          moveId: 45,
          moveName: 'growl',
          method: 'level-up',
          versionGroup: 'red-blue',
          versionGroupId: 1,
          level: 1,
        ),
        MoveLearnDto(
          moveId: 85,
          moveName: 'thunderbolt',
          method: 'machine',
          versionGroup: 'red-blue',
          versionGroupId: 1,
          level: 0,
        ),
        MoveLearnDto(
          moveId: 45,
          moveName: 'growl',
          method: 'level-up',
          versionGroup: 'gold-silver',
          versionGroupId: 3,
          level: 1,
        ),
      ],
      eggGroups: const [],
      games: const [],
      evolutionChainId: null,
      evolutionNodes: const [],
      forms: const [],
    );
    await repo.refreshDetail(25);

    final moves = await repo
        .watchMoves(
          25,
          versionGroup: 'red-blue',
          method: 'level-up',
          orderByLevel: true,
        )
        .first;
    expect(moves.map((m) => m.name), ['growl', 'thunderbolt']);
    expect(await repo.watchVersionGroups(25).first, [
      'gold-silver',
      'red-blue',
    ]);
  });
}
