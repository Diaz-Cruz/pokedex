import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/core/database/app_database.dart';
import 'package:pokedex/core/network/remote_exception.dart';
import 'package:pokedex/core/sync/sync_status.dart';
import 'package:pokedex/features/catalog/data/catalog_sync_service.dart';
import 'package:pokedex/features/catalog/data/datasources/catalog_local_data_source.dart';

import '../../../helpers/fakes.dart';

void main() {
  late AppDatabase db;
  late FakeRemote remote;
  late CatalogSyncService sync;
  late List<Duration> waits;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    waits = [];
    remote = FakeRemote([for (var id = 1; id <= 5; id++) dto(id)]);
    sync = CatalogSyncService(
      remote,
      CatalogLocalDataSource(db),
      pageSize: 2,
      now: () => DateTime(2026, 1, 1),
      wait: (delay) async => waits.add(delay),
    );
  });
  tearDown(() => db.close());

  Future<int> count(TableInfo<Table, dynamic> table) async =>
      (await db.select(table).get()).length;
  Future<SyncMetadataRow> meta() => db.select(db.syncMetadataTable).getSingle();

  test('1. sincroniza todas las páginas y marca completed', () async {
    await sync.sync();

    expect(remote.requestedOffsets, [0, 2, 4]);
    expect(await count(db.pokemonTable), 5);
    expect(await count(db.typeTable), 2);
    expect(await count(db.pokemonTypeTable), 5);
    expect((await meta()).status, SyncStatus.completed);
    expect((await meta()).nextOffset, 0);
  });

  test('2. tres syncs forzados no crean duplicados (PA-13)', () async {
    for (var i = 0; i < 3; i++) {
      await sync.sync(force: true);
    }

    expect(await count(db.pokemonTable), 5);
    expect(await count(db.typeTable), 2);
    expect(await count(db.pokemonTypeTable), 5);
  });

  test(
    '3. un fallo conserva lo guardado y se reanuda desde ahí (PA-09)',
    () async {
      remote.failAtOffset = 2;
      await expectLater(sync.sync(), throwsA(isA<NoNetworkException>()));

      expect(await count(db.pokemonTable), 2);
      expect((await meta()).status, SyncStatus.failed);
      expect((await meta()).nextOffset, 2);

      remote
        ..failAtOffset = null
        ..requestedOffsets.clear();
      await sync.sync();

      expect(remote.requestedOffsets, [2, 4]);
      expect(await count(db.pokemonTable), 5);
    },
  );

  test(
    '4. dos llamadas simultáneas comparten un solo sync (RNF-RES-03)',
    () async {
      await Future.wait([sync.sync(), sync.sync()]);

      expect(remote.requestedOffsets, [0, 2, 4]);
    },
  );

  test('5. el sync nunca toca los favoritos (PS-11)', () async {
    await sync.sync();
    await db
        .into(db.favoriteTable)
        .insert(
          FavoriteTableCompanion(
            pokemonId: const Value(1),
            createdAt: Value(DateTime(2026, 1, 1)),
          ),
        );

    await sync.sync(force: true);

    expect(await count(db.favoriteTable), 1);
  });

  test('6. con datos vigentes no se pide nada', () async {
    await sync.sync();
    remote.requestedOffsets.clear();

    await sync.sync();

    expect(remote.requestedOffsets, isEmpty);
  });

  test('7. un syncing huérfano se convierte en failed al arrancar', () async {
    final local = CatalogLocalDataSource(db);
    await local.setStatus(SyncStatus.syncing);

    await sync.recoverInterrupted();

    expect((await meta()).status, SyncStatus.failed);
  });

  test('8. un detalle a medias también se recupera al arrancar', () async {
    await db
        .into(db.syncMetadataTable)
        .insert(
          const SyncMetadataTableCompanion(
            resourceKey: Value('pokemon:25'),
            status: Value(SyncStatus.waitingRetry),
          ),
        );

    await sync.recoverInterrupted();

    expect((await meta()).status, SyncStatus.failed);
  });

  test('9. un fallo pasajero reintenta solo esa página', () async {
    remote.failAtOffset = null;
    await sync.sync();
    remote.requestedOffsets.clear();
    remote.failures.addAll(const [
      ServerErrorException(503),
      RemoteTimeoutException(),
    ]);

    await sync.sync(force: true);

    // La primera página se pide tres veces; las demás, una.
    expect(remote.requestedOffsets, [0, 0, 0, 2, 4]);
    expect(waits, hasLength(2));
    expect(waits[1], greaterThan(waits[0]));
    expect((await meta()).status, SyncStatus.completed);
  });

  test('10. tras el cuarto fallo se rinde y conserva lo guardado', () async {
    await sync.sync();
    remote.requestedOffsets.clear();
    remote.failures.addAll(List.filled(4, const ServerErrorException(503)));

    await expectLater(
      sync.sync(force: true),
      throwsA(isA<ServerErrorException>()),
    );

    expect(remote.requestedOffsets, [0, 0, 0, 0]);
    expect(waits, hasLength(3));
    expect((await meta()).status, SyncStatus.failed);
    expect(await count(db.pokemonTable), 5);
  });
}
