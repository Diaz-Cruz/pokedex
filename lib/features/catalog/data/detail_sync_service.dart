import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/sync/retry.dart';
import '../../../core/sync/sync_status.dart';
import 'datasources/detail_local_data_source.dart';
import 'datasources/detail_remote_data_source.dart';

class DetailSyncService {
  DetailSyncService(
    this._remote,
    this._local, {
    DateTime Function()? now,
    Future<void> Function(Duration delay) wait = Future<void>.delayed,
  }) : _now = now ?? DateTime.now,
       _wait = wait;

  final DetailRemoteDataSource _remote;
  final DetailLocalDataSource _local;
  final DateTime Function() _now;
  final Future<void> Function(Duration delay) _wait;

  static const maxAge = Duration(hours: 24);

  // Un Future en curso por recurso: 'pokemon:25', 'type_efficacy'...
  final _running = <String, Future<void>>{};

  Future<void> syncDetail(int id, {bool force = false}) =>
      _singleFlight(detailKey(id), () => _runDetail(id, force: force));

  Future<void> ensureTypeEfficacy() =>
      _singleFlight(typeEfficacyKey, _runEfficacy);

  // El cuerpo va entre llaves a propósito: remove() devuelve el propio Future
  // y whenComplete lo esperaría, es decir, se esperaría a sí mismo.
  Future<void> _singleFlight(String key, Future<void> Function() task) =>
      _running[key] ??= task().whenComplete(() {
        _running.remove(key);
      });

  Future<void> _runDetail(int id, {required bool force}) async {
    final key = detailKey(id);
    final meta = await _local.getMeta(key);
    final last = meta?.lastSuccessAt;
    final fresh =
        meta?.status == SyncStatus.completed &&
        last != null &&
        _now().difference(last) < maxAge;
    if (!force && fresh) return;

    await _local.setStatus(key, SyncStatus.syncing);
    try {
      final dto = await retrying(
        () => _remote.fetchDetail(id),
        wait: _wait,
        onRetry: (attempt, delay, error) {
          debugPrint(
            '[sync] $key: intento $attempt falló (${error.runtimeType}); '
            'reintento en ${delay.inMilliseconds} ms',
          );
          unawaited(_local.setStatus(key, SyncStatus.waitingRetry));
        },
      );
      await _local.saveDetail(dto, now: _now());
      // La huella se calcula con lo que quedó en la base, no con la respuesta.
      final hash = await _local.detailFingerprint(id);
      if (hash != null) await _local.setContentHash(key, hash);
    } catch (_) {
      await _local.setStatus(key, SyncStatus.failed);
      rethrow;
    }
  }

  Future<void> _runEfficacy() async {
    final meta = await _local.getMeta(typeEfficacyKey);
    // Las reglas del juego no cambian: se descarga una sola vez.
    if (meta?.status == SyncStatus.completed) return;
    final rows = await _remote.fetchTypeEfficacy();
    await _local.saveTypeEfficacy(rows, now: _now());
  }
}

final detailSyncServiceProvider = Provider<DetailSyncService>(
  (ref) => DetailSyncService(
    ref.watch(detailRemoteDataSourceProvider),
    ref.watch(detailLocalDataSourceProvider),
  ),
);
