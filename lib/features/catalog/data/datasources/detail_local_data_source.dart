import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/database_provider.dart';
import '../../../../core/sync/sync_status.dart';
import '../dto/pokemon_detail_dto.dart';
import '../integrity/fingerprint.dart';

typedef AbilityEntryRow = ({AbilityRow ability, PokemonAbilityRow link});
typedef MoveEntryRow = ({MoveRow move, PokemonMoveRow learn});
typedef PokemonDetailRows = ({
  PokemonRow pokemon,
  List<TypeRow> types,
  List<PokemonStatRow> stats,
  List<AbilityEntryRow> abilities,
  List<EvolutionNodeRow> evolution,
  List<PokemonRow> forms,
  List<TypeEfficacyRow> efficacy,
  SyncMetadataRow? meta,
});

String detailKey(int id) => 'pokemon:$id';
const typeEfficacyKey = 'type_efficacy';

class DetailLocalDataSource {
  DetailLocalDataSource(this._db);

  final AppDatabase _db;

  Future<SyncMetadataRow?> getMeta(String key) => (_db.select(
    _db.syncMetadataTable,
  )..where((m) => m.resourceKey.equals(key))).getSingleOrNull();

  Future<void> setStatus(String key, SyncStatus status) => _db
      .into(_db.syncMetadataTable)
      .insertOnConflictUpdate(
        SyncMetadataTableCompanion(
          resourceKey: Value(key),
          status: Value(status),
        ),
      );

  Future<Map<int, String>> getTypeNames() async => {
    for (final t in await _db.select(_db.typeTable).get()) t.id: t.name,
  };

  // Todo el detalle y su metadato en una sola transacción.
  Future<void> saveDetail(PokemonDetailDto d, {required DateTime now}) {
    final uniqueMoves = {for (final m in d.moves) m.moveId: m}.values;

    return _db.batch((b) {
      // Formas alternativas: filas mínimas, su detalle se pide al elegirlas.
      b.insertAllOnConflictUpdate(_db.pokemonTable, [
        for (final f in d.forms)
          if (f.id != d.id && !f.isDefault)
            PokemonTableCompanion(
              id: Value(f.id),
              name: Value(f.name),
              speciesId: Value(d.speciesId),
              isDefault: const Value(false),
              updatedAt: Value(now),
            ),
      ]);
      b.insertAllOnConflictUpdate(_db.pokemonTable, [
        PokemonTableCompanion(
          id: Value(d.id),
          name: Value(d.name),
          speciesId: Value(d.speciesId),
          isDefault: Value(d.isDefault),
          generationId: Value(d.generationId),
          baseStatTotal: Value(d.baseStatTotal),
          spriteUrl: Value(d.artworkUrl),
          shinyUrl: Value(d.shinyUrl),
          heightDm: Value(d.heightDm),
          weightHg: Value(d.weightHg),
          evolutionChainId: Value(d.evolutionChainId),
          eggGroupsJson: Value(jsonEncode(d.eggGroups)),
          gamesJson: Value(jsonEncode(d.games)),
          updatedAt: Value(now),
        ),
      ]);

      b.insertAllOnConflictUpdate(_db.typeTable, [
        for (final t in d.types)
          TypeTableCompanion(id: Value(t.typeId), name: Value(t.typeName)),
      ]);
      b.deleteWhere(_db.pokemonTypeTable, (l) => l.pokemonId.equals(d.id));
      b.insertAll(_db.pokemonTypeTable, [
        for (final t in d.types)
          PokemonTypeTableCompanion(
            pokemonId: Value(d.id),
            typeId: Value(t.typeId),
            slot: Value(t.slot),
          ),
      ]);

      b.deleteWhere(_db.pokemonStatTable, (s) => s.pokemonId.equals(d.id));
      b.insertAll(_db.pokemonStatTable, [
        for (final e in d.stats.entries)
          PokemonStatTableCompanion(
            pokemonId: Value(d.id),
            statName: Value(e.key),
            baseStat: Value(e.value),
          ),
      ]);

      b.insertAllOnConflictUpdate(_db.abilityTable, [
        for (final a in d.abilities)
          AbilityTableCompanion(
            id: Value(a.abilityId),
            name: Value(a.name),
            effectSummary: Value(a.shortEffect),
          ),
      ]);
      b.deleteWhere(_db.pokemonAbilityTable, (l) => l.pokemonId.equals(d.id));
      b.insertAll(_db.pokemonAbilityTable, [
        for (final a in d.abilities)
          PokemonAbilityTableCompanion(
            pokemonId: Value(d.id),
            abilityId: Value(a.abilityId),
            slot: Value(a.slot),
            isHidden: Value(a.isHidden),
          ),
      ]);

      b.insertAllOnConflictUpdate(_db.moveTable, [
        for (final m in uniqueMoves)
          MoveTableCompanion(id: Value(m.moveId), name: Value(m.moveName)),
      ]);
      b.deleteWhere(_db.pokemonMoveTable, (l) => l.pokemonId.equals(d.id));
      // Upsert: la API puede repetir la misma combinación y violaría la PK.
      b.insertAllOnConflictUpdate(_db.pokemonMoveTable, [
        for (final m in d.moves)
          PokemonMoveTableCompanion(
            pokemonId: Value(d.id),
            moveId: Value(m.moveId),
            versionGroup: Value(m.versionGroup),
            versionGroupId: Value(m.versionGroupId),
            learnMethod: Value(m.method),
            level: Value(m.level),
          ),
      ]);

      final chainId = d.evolutionChainId;
      if (chainId != null) {
        b.deleteWhere(_db.evolutionNodeTable, (e) => e.chainId.equals(chainId));
        b.insertAll(_db.evolutionNodeTable, [
          for (final n in d.evolutionNodes)
            EvolutionNodeTableCompanion(
              speciesId: Value(n.speciesId),
              chainId: Value(n.chainId),
              name: Value(n.name),
              evolvesFromSpeciesId: Value(n.evolvesFromSpeciesId),
              trigger: Value(n.trigger),
              minLevel: Value(n.minLevel),
              item: Value(n.item),
              minHappiness: Value(n.minHappiness),
              timeOfDay: Value(n.timeOfDay),
            ),
        ]);
      }

      b.insertAllOnConflictUpdate(_db.syncMetadataTable, [
        SyncMetadataTableCompanion(
          resourceKey: Value(detailKey(d.id)),
          status: const Value(SyncStatus.completed),
          lastSuccessAt: Value(now),
        ),
      ]);
    });
  }

  Future<void> saveTypeEfficacy(
    List<TypeEfficacyDto> rows, {
    required DateTime now,
  }) {
    return _db.batch((b) {
      b.deleteAll(_db.typeEfficacyTable);
      b.insertAll(_db.typeEfficacyTable, [
        for (final r in rows)
          TypeEfficacyTableCompanion(
            attackingTypeId: Value(r.attackingTypeId),
            defendingTypeId: Value(r.defendingTypeId),
            factor: Value(r.factor),
          ),
      ]);
      b.insertAllOnConflictUpdate(_db.syncMetadataTable, [
        SyncMetadataTableCompanion(
          resourceKey: const Value(typeEfficacyKey),
          status: const Value(SyncStatus.completed),
          lastSuccessAt: Value(now),
        ),
      ]);
    });
  }

  // El detalle se arma con varias consultas; readsFrom declara todas las
  // tablas de las que depende para que el stream emita si cambia cualquiera.
  Stream<PokemonDetailRows?> watchDetail(int id) => _db
      .customSelect(
        'SELECT 1',
        readsFrom: {
          _db.pokemonTable,
          _db.pokemonTypeTable,
          _db.typeTable,
          _db.pokemonStatTable,
          _db.pokemonAbilityTable,
          _db.abilityTable,
          _db.evolutionNodeTable,
          _db.typeEfficacyTable,
          _db.syncMetadataTable,
        },
      )
      .watch()
      .asyncMap((_) => _loadDetail(id));

  Future<PokemonDetailRows?> _loadDetail(int id) async {
    final pokemon = await (_db.select(
      _db.pokemonTable,
    )..where((p) => p.id.equals(id))).getSingleOrNull();
    // Sin fila, o fila del catálogo sin detalle: todavía no se descargó.
    if (pokemon == null || pokemon.heightDm == null) return null;

    final types =
        await (_db.select(_db.typeTable).join([
                innerJoin(
                  _db.pokemonTypeTable,
                  _db.pokemonTypeTable.typeId.equalsExp(_db.typeTable.id),
                ),
              ])
              ..where(_db.pokemonTypeTable.pokemonId.equals(id))
              ..orderBy([OrderingTerm.asc(_db.pokemonTypeTable.slot)]))
            .map((r) => r.readTable(_db.typeTable))
            .get();

    final stats = await (_db.select(
      _db.pokemonStatTable,
    )..where((s) => s.pokemonId.equals(id))).get();

    final abilities =
        await (_db.select(_db.abilityTable).join([
                innerJoin(
                  _db.pokemonAbilityTable,
                  _db.pokemonAbilityTable.abilityId.equalsExp(
                    _db.abilityTable.id,
                  ),
                ),
              ])
              ..where(_db.pokemonAbilityTable.pokemonId.equals(id))
              ..orderBy([OrderingTerm.asc(_db.pokemonAbilityTable.slot)]))
            .map(
              (r) => (
                ability: r.readTable(_db.abilityTable),
                link: r.readTable(_db.pokemonAbilityTable),
              ),
            )
            .get();

    final chainId = pokemon.evolutionChainId;
    final evolution = chainId == null
        ? <EvolutionNodeRow>[]
        : await (_db.select(_db.evolutionNodeTable)
                ..where((e) => e.chainId.equals(chainId))
                ..orderBy([(e) => OrderingTerm.asc(e.speciesId)]))
              .get();

    final speciesId = pokemon.speciesId ?? pokemon.id;
    final forms =
        await (_db.select(_db.pokemonTable)
              ..where((p) => p.speciesId.equals(speciesId))
              ..orderBy([(p) => OrderingTerm.asc(p.id)]))
            .get();

    return (
      pokemon: pokemon,
      types: types,
      stats: stats,
      abilities: abilities,
      evolution: evolution,
      forms: forms,
      efficacy: await _db.select(_db.typeEfficacyTable).get(),
      meta: await getMeta(detailKey(id)),
    );
  }

  // Huella de todo lo que el detalle trajo de PokeAPI, leído de la base y en
  // un orden fijo. Devuelve null si el detalle no está descargado.
  // La imagen principal queda fuera: también la escribe el catálogo.
  Future<String?> detailFingerprint(int id) async {
    final d = await _loadDetail(id);
    if (d == null) return null;

    final pm = _db.pokemonMoveTable;
    final moves =
        await (_db.select(pm).join([
                innerJoin(_db.moveTable, _db.moveTable.id.equalsExp(pm.moveId)),
              ])
              ..where(pm.pokemonId.equals(id))
              ..orderBy([
                OrderingTerm.asc(pm.moveId),
                OrderingTerm.asc(pm.versionGroup),
                OrderingTerm.asc(pm.learnMethod),
                OrderingTerm.asc(pm.level),
              ]))
            .get();
    final stats = [...d.stats]
      ..sort((a, b) => a.statName.compareTo(b.statName));

    final p = d.pokemon;
    return fingerprint([
      [
        p.name,
        p.speciesId,
        p.isDefault,
        p.heightDm,
        p.weightHg,
        p.shinyUrl,
        p.generationId,
        p.baseStatTotal,
        p.eggGroupsJson,
        p.gamesJson,
        p.evolutionChainId,
      ],
      [for (final t in d.types) t.name],
      [
        for (final s in stats) [s.statName, s.baseStat],
      ],
      [
        for (final a in d.abilities)
          [
            a.ability.id,
            a.ability.name,
            a.ability.effectSummary,
            a.link.slot,
            a.link.isHidden,
          ],
      ],
      [
        for (final n in d.evolution)
          [
            n.speciesId,
            n.name,
            n.evolvesFromSpeciesId,
            n.trigger,
            n.minLevel,
            n.item,
          ],
      ],
      [
        for (final m in moves)
          [
            m.readTable(pm).moveId,
            m.readTable(_db.moveTable).name,
            m.readTable(pm).versionGroup,
            m.readTable(pm).learnMethod,
            m.readTable(pm).level,
          ],
      ],
    ]);
  }

  Future<void> setContentHash(String key, String hash) =>
      (_db.update(_db.syncMetadataTable)
            ..where((m) => m.resourceKey.equals(key)))
          .write(SyncMetadataTableCompanion(contentHash: Value(hash)));

  // Detalles que alguna vez se verificaron contra PokeAPI.
  Future<List<int>> verifiedDetailIds() async {
    final rows =
        await (_db.select(_db.syncMetadataTable)..where(
              (m) =>
                  m.resourceKey.like('pokemon:%') &
                  (m.status.equalsValue(SyncStatus.completed) |
                      m.contentHash.isNotNull()),
            ))
            .get();
    return [for (final r in rows) int.parse(r.resourceKey.split(':').last)];
  }

  // Filtro y orden en SQL, sobre idx_pokemon_moves_lookup.
  Stream<List<MoveEntryRow>> watchMoves(
    int id, {
    required String versionGroup,
    required String method,
    required bool orderByLevel,
  }) {
    final pm = _db.pokemonMoveTable;
    final query =
        _db.select(pm).join([
            innerJoin(_db.moveTable, _db.moveTable.id.equalsExp(pm.moveId)),
          ])
          ..where(
            pm.pokemonId.equals(id) &
                pm.versionGroup.equals(versionGroup) &
                pm.learnMethod.equals(method),
          )
          ..orderBy([
            if (orderByLevel) OrderingTerm.asc(pm.level),
            OrderingTerm.asc(_db.moveTable.name),
          ]);
    return query.watch().map(
      (rows) => [
        for (final r in rows)
          (move: r.readTable(_db.moveTable), learn: r.readTable(pm)),
      ],
    );
  }

  // La versión más reciente primero.
  Stream<List<String>> watchVersionGroups(int id) {
    final pm = _db.pokemonMoveTable;
    final query = _db.selectOnly(pm, distinct: true)
      ..addColumns([pm.versionGroupId, pm.versionGroup])
      ..where(pm.pokemonId.equals(id))
      ..orderBy([OrderingTerm.desc(pm.versionGroupId)]);
    return query.watch().map(
      (rows) => [for (final r in rows) r.read(pm.versionGroup)!],
    );
  }
}

final detailLocalDataSourceProvider = Provider<DetailLocalDataSource>(
  (ref) => DetailLocalDataSource(ref.watch(appDatabaseProvider)),
);
