import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/sync/sync_status.dart';
import 'datasources/catalog_local_data_source.dart';
import 'datasources/catalog_queries.dart';
import 'datasources/catalog_remote_data_source.dart';

class CatalogSyncService {
  CatalogSyncService(
    this._remote,
    this._local, {
    this.pageSize = catalogPageSize,
    this.maxAge = const Duration(hours: 24),
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final CatalogRemoteDataSource _remote;
  final CatalogLocalDataSource _local;
  final int pageSize;
  final Duration maxAge;
  final DateTime Function() _now;

  Future<void>? _running;

  Future<void> sync({bool force = false}) =>
      _running ??= _run(force: force).whenComplete(() => _running = null);

  Future<void> recoverInterrupted() async {
    final meta = await _local.getMeta();
    if (meta?.status == SyncStatus.syncing) {
      await _local.setStatus(SyncStatus.failed);
      debugPrint(
        '[sync] sync interrumpido detectado en offset=${meta!.nextOffset}',
      );
    }
  }

  Future<void> _run({required bool force}) async {
    final meta = await _local.getMeta();
    if (!force && _isFresh(meta)) {
      debugPrint('[sync] catálogo vigente; no se pide nada');
      return;
    }

    var offset = meta?.nextOffset ?? 0;
    await _local.setStatus(SyncStatus.syncing);
    debugPrint('[sync] inicio desde offset=$offset');

    try {
      while (true) {
        final page = await _remote.fetchPage(limit: pageSize, offset: offset);
        if (page.pokemon.isEmpty) break;
        offset += page.pokemon.length;
        await _local.savePage(page, nextOffset: offset, now: _now());
        debugPrint('[sync] página guardada: $offset/${page.total}');
        if (offset >= page.total) break;
      }
      await _local.markCompleted(_now());
      debugPrint('[sync] completado');
    } catch (e) {
      await _local.setStatus(SyncStatus.failed);
      debugPrint('[sync] falló en offset=$offset: $e');
      rethrow;
    }
  }

  bool _isFresh(SyncMetadataRow? meta) {
    final last = meta?.lastSuccessAt;
    return meta?.status == SyncStatus.completed &&
        last != null &&
        _now().difference(last) < maxAge;
  }
}

final catalogSyncServiceProvider = Provider<CatalogSyncService>(
  (ref) => CatalogSyncService(
    ref.watch(catalogRemoteDataSourceProvider),
    ref.watch(catalogLocalDataSourceProvider),
  ),
);
