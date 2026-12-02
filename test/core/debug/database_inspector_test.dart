import 'dart:async';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/core/database/app_database.dart';
import 'package:pokedex/core/debug/database_inspector.dart';

void main() {
  late AppDatabase db;
  late DatabaseInspector inspector;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    inspector = DatabaseInspector(db);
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

  test('cuenta las filas de cada tabla', () async {
    final counts = await inspector.tableCounts();

    expect(counts['pokemon'], 1);
    expect(counts['favorites'], 0);
    expect(counts.keys, contains('sync_metadata'));
  });

  test('una consulta devuelve filas con sus columnas', () async {
    final rows = await inspector.run('SELECT id, name FROM pokemon');

    expect(rows.single, {'id': 25, 'name': 'pikachu'});
  });

  test('un UPDATE escrito a mano hace emitir a los watch()', () async {
    final names = StreamIterator(
      db.select(db.pokemonTable).watch().map((rows) => rows.single.name),
    );
    expect(await names.moveNext(), isTrue);
    expect(names.current, 'pikachu');

    await inspector.run(
      "UPDATE pokemon SET name = 'pikachu-hackeado' WHERE id = 25",
    );

    expect(await names.moveNext(), isTrue);
    expect(names.current, 'pikachu-hackeado');
    await names.cancel();
  });

  test('un SQL inválido lanza y no rompe la base', () async {
    await expectLater(inspector.run('SELEC nada'), throwsA(anything));
    expect((await inspector.tableCounts())['pokemon'], 1);
  });
}
