import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'pokemon_image_cache.dart';

// Qué imágenes hay ya en el teléfono. Detrás de un contrato propio para
// sustituirlo en las pruebas, que no tienen caché en disco.
abstract interface class ImageStore {
  Future<bool> isStored(String url);
  Future<bool> download(String url);
}

class CacheManagerImageStore implements ImageStore {
  CacheManagerImageStore(this._cache);

  final CacheManager _cache;

  // Las imágenes del catálogo y el detalle se guardan con su URL como clave
  // en esta misma caché: lo que el usuario ya vio es lo que aparece aquí.
  @override
  Future<bool> isStored(String url) async =>
      await _cache.getFileFromCache(url) != null;

  @override
  Future<bool> download(String url) async {
    try {
      await _cache.downloadFile(url);
      return true;
    } catch (_) {
      return false;
    }
  }
}

final imageStoreProvider = Provider<ImageStore>(
  (ref) => CacheManagerImageStore(pokemonImageCache),
);
