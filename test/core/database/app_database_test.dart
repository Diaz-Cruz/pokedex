import 'dart:async';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/core/database/app_database.dart';

void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  PokemonTableCompanion pokemon(int id, String name) => PokemonTableCompanion(
    id: Value(id),
    name: Value(name),
    updatedAt: Value(DateTime(2026, 1, 1)),
  );

  test('insertar el mismo id dos veces deja una sola fila', () async {
    await db
        .into(db.pokemonTable)
        .insertOnConflictUpdate(pokemon(25, 'pikachu'));
    await db
        .into(db.pokemonTable)
        .insertOnConflictUpdate(pokemon(25, 'pikachu-v2'));

    final rows = await db.select(db.pokemonTable).get();
    expect(rows, hasLength(1));
    expect(rows.single.name, 'pikachu-v2');
  });

  test('un favorito de un pokemon inexistente es rechazado', () async {
    final favorito = FavoriteTableCompanion(
      pokemonId: const Value(999),
      createdAt: Value(DateTime(2026, 1, 1)),
    );
    await expectLater(
      db.into(db.favoriteTable).insert(favorito),
      throwsA(isA<Exception>()),
    );
  });

  test('watch() vuelve a emitir cuando la tabla cambia', () async {
    final counts = StreamIterator(
      db.select(db.pokemonTable).watch().map((rows) => rows.length),
    );

    expect(await counts.moveNext(), isTrue);
    expect(counts.current, 0);

    await db.into(db.pokemonTable).insert(pokemon(1, 'bulbasaur'));

    expect(await counts.moveNext(), isTrue);
    expect(counts.current, 1);
    await counts.cancel();
  });
}
