import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/sync/retry.dart';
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
    Future<void> Function(Duration delay) wait = Future<void>.delayed,
  }) : _now = now ?? DateTime.now,
       _wait = wait;

  final CatalogRemoteDataSource _remote;
  final CatalogLocalDataSource _local;
  final int pageSize;
  final Duration maxAge;
  final DateTime Function() _now;
  final Future<void> Function(Duration delay) _wait;

  Future<void>? _running;

  // Un solo sync a la vez: quien llame mientras hay uno en curso recibe el
  // mismo Future en lugar de lanzar otro.
  Future<void> sync({bool force = false}) =>
      _running ??= _run(force: force).whenComplete(() => _running = null);

  // Lo que quedó en curso al cerrarse la app pasa a failed, sea el catálogo o
  // un detalle. El offset guardado se conserva.
  Future<void> recoverInterrupted() async {
    final recovered = await _local.markInterruptedAsFailed();
    if (recovered > 0) {
      final meta = await _local.getMeta();
      debugPrint(
        '[sync] $recovered sync interrumpido(s); catálogo en '
        'offset=${meta?.nextOffset ?? 0}',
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
        // Se reintenta la página, no el sync entero: las ya guardadas no se
        // vuelven a pedir.
        final page = await retrying(
          () => _remote.fetchPage(limit: pageSize, offset: offset),
          wait: _wait,
          onRetry: (attempt, delay, error) {
            debugPrint(
              '[sync] intento $attempt falló (${error.runtimeType}); '
              'reintento en ${delay.inMilliseconds} ms',
            );
            unawaited(_local.setStatus(SyncStatus.waitingRetry));
          },
        );
        if (page.pokemon.isEmpty) break;
        offset += page.pokemon.length;
        await _local.savePage(page, nextOffset: offset, now: _now());
        debugPrint('[sync] página guardada: $offset/${page.total}');
        if (offset >= page.total) break;
      }
      await _local.markCompleted(_now());
      // La huella se calcula con lo que quedó en la base, no con la respuesta.
      await _local.setContentHash(await _local.catalogFingerprint());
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
