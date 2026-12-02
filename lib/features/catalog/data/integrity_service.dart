import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/sync/sync_status.dart';
import 'catalog_sync_service.dart';
import 'datasources/catalog_local_data_source.dart';
import 'datasources/detail_local_data_source.dart';
import 'detail_sync_service.dart';

// Detecta datos del catálogo alterados en la base y los restaura desde
// PokeAPI. Comprobar es local; solo restaurar gasta peticiones.
class IntegrityService {
  IntegrityService(
    this._catalogLocal,
    this._detailLocal,
    this._catalogSync,
    this._detailSync,
  );

  final CatalogLocalDataSource _catalogLocal;
  final DetailLocalDataSource _detailLocal;
  final CatalogSyncService _catalogSync;
  final DetailSyncService _detailSync;

  Future<int>? _running;

  // Devuelve true si el detalle estaba alterado y se restauró.
  Future<bool> checkDetail(int id) async {
    final meta = await _detailLocal.getMeta(detailKey(id));
    if (!_wasVerified(meta)) return false;
    if (await _detailLocal.detailFingerprint(id) == meta!.contentHash) {
      return false;
    }
    debugPrint(
      '[integridad] pokemon:$id alterado localmente → restaurando desde '
      'PokeAPI',
    );
    // Prevalece el remoto: un sync forzado sobrescribe con lo que diga la API.
    await _detailSync.syncDetail(id, force: true);
    return true;
  }

  // Devuelve cuántos recursos se restauraron. Varias llamadas a la vez
  // comparten la misma pasada.
  Future<int> checkAll() =>
      _running ??= _checkAll().whenComplete(() => _running = null);

  Future<int> _checkAll() async {
    var restored = 0;
    // Primero los detalles: restaurar uno reescribe también su fila del
    // catálogo, y a menudo eso basta para que la huella del catálogo coincida.
    for (final id in await _detailLocal.verifiedDetailIds()) {
      if (await checkDetail(id)) restored++;
    }

    final meta = await _catalogLocal.getMeta();
    if (!_wasVerified(meta)) return restored;
    if (await _catalogLocal.catalogFingerprint() == meta!.contentHash) {
      return restored;
    }
    debugPrint('[integridad] catálogo alterado localmente → resincronizando');
    await _catalogSync.sync(force: true);
    return restored + 1;
  }

  // Hay algo con qué comparar si el recurso se completó alguna vez. Una
  // restauración que falló deja el estado en failed pero conserva la huella:
  // así se vuelve a intentar en la siguiente comprobación.
  bool _wasVerified(SyncMetadataRow? meta) =>
      meta != null &&
      (meta.status == SyncStatus.completed || meta.contentHash != null);
}

final integrityServiceProvider = Provider<IntegrityService>(
  (ref) => IntegrityService(
    ref.watch(catalogLocalDataSourceProvider),
    ref.watch(detailLocalDataSourceProvider),
    ref.watch(catalogSyncServiceProvider),
    ref.watch(detailSyncServiceProvider),
  ),
);
