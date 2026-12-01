import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/core/database/app_database.dart';
import 'package:pokedex/features/catalog/data/datasources/catalog_local_data_source.dart';
import 'package:pokedex/features/catalog/data/datasources/search_term.dart';
import 'package:pokedex/features/catalog/domain/catalog_query.dart';

void main() {
  late AppDatabase db;
  late CatalogLocalDataSource local;

  Future<void> seed(
    int id,
    String name,
    int gen,
    int bst,
    List<(int, String)> types, {
    bool isDefault = true,
  }) async {
    await db
        .into(db.pokemonTable)
        .insert(
          PokemonTableCompanion(
            id: Value(id),
            name: Value(name),
            generationId: Value(gen),
            baseStatTotal: Value(bst),
            isDefault: Value(isDefault),
            updatedAt: Value(DateTime(2026, 1, 1)),
          ),
        );
    for (final (i, (typeId, typeName)) in types.indexed) {
      await db
          .into(db.typeTable)
          .insertOnConflictUpdate(
            TypeTableCompanion(id: Value(typeId), name: Value(typeName)),
          );
      await db
          .into(db.pokemonTypeTable)
          .insert(
            PokemonTypeTableCompanion(
              pokemonId: Value(id),
              typeId: Value(typeId),
              slot: Value(i + 1),
            ),
          );
    }
  }

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    local = CatalogLocalDataSource(db);
    await seed(1, 'bulbasaur', 1, 318, [(12, 'grass'), (4, 'poison')]);
    await seed(6, 'charizard', 1, 534, [(10, 'fire'), (3, 'flying')]);
    await seed(122, 'mr-mime', 1, 460, [(14, 'psychic'), (18, 'fairy')]);
    await seed(152, 'chikorita', 2, 318, [(12, 'grass')]);
    await seed(10100, 'raichu-alola', 1, 485, [
      (13, 'electric'),
    ], isDefault: false);
  });
  tearDown(() => db.close());

  Future<List<int>> ids(CatalogQuery q) async => [
    for (final e in await local.watchCatalog(q).first) e.pokemon.id,
  ];

  test('sin filtros: solo formas por defecto, por número', () async {
    expect(await ids(const CatalogQuery()), [1, 6, 122, 152]);
  });

  test('"Mr. Mime" encuentra mr-mime', () async {
    expect(await ids(const CatalogQuery(search: 'Mr. Mime')), [122]);
  });

  test(
    'la búsqueda encuentra el texto en cualquier parte del nombre',
    () async {
      expect(await ids(const CatalogQuery(search: 'ZAR')), [6]);
    },
  );

  test('los comodines de LIKE no devuelven todo el catálogo', () async {
    expect(normalizeSearch('%'), '');
    expect(normalizeSearch('_a_'), 'a');
    expect(await ids(const CatalogQuery(search: 'b_l')), isEmpty);
  });

  test('filtro por tipo conserva los dos tipos de cada Pokémon', () async {
    final rows = await local
        .watchCatalog(const CatalogQuery(type: 'grass'))
        .first;

    expect(rows.map((e) => e.pokemon.id), [1, 152]);
    expect(rows.first.types, ['grass', 'poison']);
  });

  test('filtro por generación', () async {
    expect(await ids(const CatalogQuery(generation: 2)), [152]);
  });

  test('búsqueda, tipo y generación se combinan', () async {
    expect(
      await ids(
        const CatalogQuery(search: 'chi', type: 'grass', generation: 2),
      ),
      [152],
    );
    expect(
      await ids(const CatalogQuery(search: 'chi', type: 'fire', generation: 2)),
      isEmpty,
    );
  });

  test('orden por nombre', () async {
    expect(await ids(const CatalogQuery(sort: CatalogSort.name)), [
      1,
      6,
      152,
      122,
    ]);
  });

  test('orden por total: mayor primero; empate, por número', () async {
    expect(await ids(const CatalogQuery(sort: CatalogSort.statTotal)), [
      6,
      122,
      1,
      152,
    ]);
  });

  test('el conteo local ignora formas', () async {
    expect(await local.watchLocalCount().first, 4);
  });

  test('las generaciones ofrecidas son las que hay en la base', () async {
    expect(await local.watchGenerations().first, [1, 2]);
  });

  test('la lista filtrada se actualiza sola si llega otro Pokémon', () async {
    final results = local
        .watchCatalog(const CatalogQuery(type: 'fire'))
        .map((rows) => [for (final r in rows) r.pokemon.id]);
    final updated = expectLater(results, emitsThrough([4, 6]));

    await seed(4, 'charmander', 1, 309, [(10, 'fire')]);

    await updated;
  });
}
