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
}
