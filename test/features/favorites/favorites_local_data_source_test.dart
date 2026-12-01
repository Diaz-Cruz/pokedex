import 'dart:async';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/core/database/app_database.dart';
import 'package:pokedex/features/favorites/data/favorites_local_data_source.dart';

void main() {
  late AppDatabase db;
  late FavoritesLocalDataSource local;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    local = FavoritesLocalDataSource(db);
    await db
        .into(db.pokemonTable)
        .insert(
          PokemonTableCompanion(
            id: const Value(25),
            name: const Value('pikachu'),
            updatedAt: Value(DateTime(2026, 1, 1)),
          ),
        );
  });
  tearDown(() => db.close());

  test('toggle agrega y vuelve a quitar', () async {
    final states = StreamIterator(local.watchIsFavorite(25));
    expect(await states.moveNext(), isTrue);
    expect(states.current, isFalse);

    await local.toggle(25, now: DateTime(2026, 1, 1));
    expect(await states.moveNext(), isTrue);
    expect(states.current, isTrue);

    await local.toggle(25, now: DateTime(2026, 1, 1));
    expect(await states.moveNext(), isTrue);
    expect(states.current, isFalse);
    await states.cancel();
  });

  test('dos toques seguidos no dejan dos filas', () async {
    await Future.wait([
      local.toggle(25, now: DateTime(2026, 1, 1)),
      local.toggle(25, now: DateTime(2026, 1, 1)),
    ]);

    expect(await db.select(db.favoriteTable).get(), isEmpty);
  });

  test('la lista sale con el más reciente primero y con sus tipos', () async {
    await db.batch((b) {
      b.insert(
        db.pokemonTable,
        PokemonTableCompanion(
          id: const Value(6),
          name: const Value('charizard'),
          updatedAt: Value(DateTime(2026, 1, 1)),
        ),
      );
      b.insertAll(db.typeTable, const [
        TypeTableCompanion(id: Value(10), name: Value('fire')),
        TypeTableCompanion(id: Value(3), name: Value('flying')),
      ]);
      b.insertAll(db.pokemonTypeTable, const [
        PokemonTypeTableCompanion(
          pokemonId: Value(6),
          typeId: Value(3),
          slot: Value(2),
        ),
        PokemonTypeTableCompanion(
          pokemonId: Value(6),
          typeId: Value(10),
          slot: Value(1),
        ),
      ]);
    });
    await local.toggle(25, now: DateTime(2026, 1, 1));
    await local.toggle(6, now: DateTime(2026, 1, 2));

    final favorites = await local.watchFavorites().first;

    expect(favorites.map((f) => f.pokemon.id), [6, 25]);
    expect(favorites.first.types, ['fire', 'flying']);
    expect(await local.watchFavoriteIds().first, {6, 25});
  });

  test('quitar un favorito lo saca de la lista sin recargar', () async {
    await local.toggle(25, now: DateTime(2026, 1, 1));
    final counts = StreamIterator(
      local.watchFavorites().map((rows) => rows.length),
    );
    expect(await counts.moveNext(), isTrue);
    expect(counts.current, 1);

    await local.toggle(25, now: DateTime(2026, 1, 2));

    expect(await counts.moveNext(), isTrue);
    expect(counts.current, 0);
    await counts.cancel();
  });
}
