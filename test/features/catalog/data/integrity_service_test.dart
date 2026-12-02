import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/core/database/app_database.dart';
import 'package:pokedex/core/network/remote_exception.dart';
import 'package:pokedex/core/sync/sync_status.dart';
import 'package:pokedex/features/catalog/data/catalog_sync_service.dart';
import 'package:pokedex/features/catalog/data/datasources/catalog_local_data_source.dart';
import 'package:pokedex/features/catalog/data/datasources/detail_local_data_source.dart';
import 'package:pokedex/features/catalog/data/detail_sync_service.dart';
import 'package:pokedex/features/catalog/data/dto/catalog_page_dto.dart';
import 'package:pokedex/features/catalog/data/integrity_service.dart';

import '../../../helpers/detail_fakes.dart';
import '../../../helpers/fakes.dart';

void main() {
  late AppDatabase db;
  late FakeRemote catalogRemote;
  late FakeDetailRemote detailRemote;
  late CatalogSyncService catalogSync;
  late DetailSyncService detailSync;
  late IntegrityService integrity;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    // El 25 lleva en el catálogo los mismos datos que su detalle falso, como
    // ocurre con PokeAPI.
    catalogRemote = FakeRemote([
      for (var id = 1; id <= 30; id++)
        if (id == 25) pikachuLike else dto(id),
    ]);
    detailRemote = FakeDetailRemote();
    final catalogLocal = CatalogLocalDataSource(db);
    final detailLocal = DetailLocalDataSource(db);
    DateTime now() => DateTime(2026, 1, 1);
    catalogSync = CatalogSyncService(catalogRemote, catalogLocal, now: now);
    detailSync = DetailSyncService(detailRemote, detailLocal, now: now);
    integrity = IntegrityService(
      catalogLocal,
      detailLocal,
      catalogSync,
      detailSync,
    );
    await catalogSync.sync();
    await detailSync.syncDetail(25);
    catalogRemote.requestedOffsets.clear();
  });
  tearDown(() => db.close());

  Future<String> nameOf(int id) async => (await (db.select(
    db.pokemonTable,
  )..where((p) => p.id.equals(id))).getSingle()).name;

  Future<SyncMetadataRow> meta(String key) => (db.select(
    db.syncMetadataTable,
  )..where((m) => m.resourceKey.equals(key))).getSingle();

  test('cada escritura verificada guarda su huella', () async {
    expect((await meta('catalog')).contentHash, hasLength(64));
    expect((await meta('pokemon:25')).contentHash, hasLength(64));
  });

  test('sin alteraciones no se pide nada', () async {
    expect(await integrity.checkAll(), 0);

    // Solo el sync inicial.
    expect(detailRemote.detailCalls, 1);
    expect(catalogRemote.requestedOffsets, isEmpty);
  });

  test('un nombre alterado se detecta y se restaura desde el remoto', () async {
    await db.customStatement(
      "UPDATE pokemon SET name = 'pikachu-hackeado' WHERE id = 25",
    );

    expect(await integrity.checkDetail(25), isTrue);

    expect(detailRemote.detailCalls, 2);
    expect(await nameOf(25), 'pokemon-25');
  });

  test('un tipo borrado también se detecta', () async {
    await db.customStatement('DELETE FROM pokemon_types WHERE pokemon_id = 25');

    await integrity.checkDetail(25);

    expect(detailRemote.detailCalls, 2);
  });

  test('una estadística alterada también se detecta', () async {
    await db.customStatement(
      "UPDATE pokemon_stats SET base_stat = 999 WHERE pokemon_id = 25 "
      "AND stat_name = 'attack'",
    );

    await integrity.checkDetail(25);

    expect(detailRemote.detailCalls, 2);
  });

  test('los favoritos no cuentan ni se tocan', () async {
    await db
        .into(db.favoriteTable)
        .insert(
          FavoriteTableCompanion(
            pokemonId: const Value(25),
            createdAt: Value(DateTime(2026, 1, 1)),
          ),
        );

    expect(await integrity.checkAll(), 0);
    // Un favorito nuevo no es una alteración.
    expect(detailRemote.detailCalls, 1);

    await db.customStatement(
      "UPDATE pokemon SET name = 'pikachu-hackeado' WHERE id = 25",
    );
    await integrity.checkAll();

    // Restaurar tampoco lo borra.
    expect(await db.select(db.favoriteTable).get(), hasLength(1));
  });

  test('restaurar el detalle arregla también su fila del catálogo: no hace '
      'falta resincronizarlo entero', () async {
    await db.customStatement(
      "UPDATE pokemon SET name = 'pikachu-hackeado' WHERE id = 25",
    );

    expect(await integrity.checkAll(), 1);

    expect(detailRemote.detailCalls, 2);
    expect(catalogRemote.requestedOffsets, isEmpty);
  });

  test('un Pokémon sin detalle descargado se restaura resincronizando el '
      'catálogo', () async {
    await db.customStatement(
      "UPDATE pokemon SET name = 'hackeado' WHERE id = 7",
    );

    expect(await integrity.checkAll(), 1);

    expect(catalogRemote.requestedOffsets, isNotEmpty);
    expect(detailRemote.detailCalls, 1);
    expect(await nameOf(7), 'pokemon-7');
    // Ya restaurado, la siguiente comprobación no pide nada.
    catalogRemote.requestedOffsets.clear();
    expect(await integrity.checkAll(), 0);
    expect(catalogRemote.requestedOffsets, isEmpty);
  });

  test('si la restauración falla, se reintenta en la siguiente '
      'comprobación', () async {
    await db.customStatement(
      "UPDATE pokemon SET name = 'pikachu-hackeado' WHERE id = 25",
    );
    detailRemote.fail = true;

    await expectLater(
      integrity.checkDetail(25),
      throwsA(isA<NoNetworkException>()),
    );
    // Los datos siguen como estaban y el recurso queda en failed.
    expect(await nameOf(25), 'pikachu-hackeado');
    expect((await meta('pokemon:25')).status, SyncStatus.failed);

    detailRemote.fail = false;
    expect(await integrity.checkAll(), 1);
    expect(await nameOf(25), 'pokemon-25');
  });
}

const pikachuLike = PokemonDto(
  id: 25,
  name: 'pokemon-25',
  generationId: 1,
  baseStatTotal: 320,
  types: [TypeSlotDto(slot: 1, typeId: 13, typeName: 'electric')],
);
