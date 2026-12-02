import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/core/database/app_database.dart';
import 'package:pokedex/core/error/failure.dart';
import 'package:pokedex/features/catalog/domain/catalog_query.dart';
import 'package:pokedex/features/catalog/data/catalog_sync_service.dart';
import 'package:pokedex/features/catalog/data/datasources/catalog_local_data_source.dart';
import 'package:pokedex/features/catalog/data/datasources/detail_local_data_source.dart';
import 'package:pokedex/features/catalog/data/detail_sync_service.dart';
import 'package:pokedex/features/catalog/data/integrity_service.dart';
import 'package:pokedex/features/catalog/data/dto/catalog_page_dto.dart';
import 'package:pokedex/features/catalog/data/pokemon_repository_impl.dart';

import '../../../helpers/detail_fakes.dart';
import '../../../helpers/fakes.dart';

void main() {
  late AppDatabase db;
  late FakeRemote remote;
  late PokemonRepositoryImpl repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    remote = FakeRemote([
      dto(1),
      const PokemonDto(
        id: 6,
        name: 'charizard',
        generationId: 1,
        baseStatTotal: 534,
        types: [
          TypeSlotDto(slot: 2, typeId: 3, typeName: 'flying'),
          TypeSlotDto(slot: 1, typeId: 10, typeName: 'fire'),
        ],
      ),
    ]);
    final local = CatalogLocalDataSource(db);
    final sync = CatalogSyncService(
      remote,
      local,
      now: () => DateTime(2026, 1, 1),
    );
    final detailLocal = DetailLocalDataSource(db);
    repo = PokemonRepositoryImpl(
      local,
      sync,
      IntegrityService(
        local,
        detailLocal,
        sync,
        DetailSyncService(FakeDetailRemote(), detailLocal),
      ),
    );
  });
  tearDown(() => db.close());

  test('watchCatalog agrupa los tipos y los ordena por slot', () async {
    await repo.refresh();
    final catalog = await repo.watchCatalog(const CatalogQuery()).first;

    expect(catalog.map((p) => p.id), [1, 6]);
    expect(catalog.last.types, ['fire', 'flying']);
  });

  test(
    'un error de red sale como NetworkFailure, no como RemoteException',
    () async {
      remote.failAtOffset = 0;

      await expectLater(repo.refresh(), throwsA(isA<NetworkFailure>()));
    },
  );
}
