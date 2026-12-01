import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/storage/key_value_store.dart';
import '../../domain/catalog_query.dart';

const _prefsKey = 'catalog_query';

// El JSON vive aquí y no en el dominio: guardar en preferencias es un
// detalle de esta app.
Map<String, Object?> _toJson(CatalogQuery q) => {
  'search': q.search,
  'type': q.type,
  'generation': q.generation,
  'sort': q.sort.name,
};

CatalogQuery _fromJson(Map<String, dynamic> json) => CatalogQuery(
  search: json['search'] as String? ?? '',
  type: json['type'] as String?,
  generation: json['generation'] as int?,
  sort: CatalogSort.values.asNameMap()[json['sort']] ?? CatalogSort.number,
);

class CatalogQueryController extends AsyncNotifier<CatalogQuery> {
  // Dentro del rango de 300 a 500 ms.
  static const debounce = Duration(milliseconds: 400);

  Timer? _searchTimer;

  @override
  Future<CatalogQuery> build() async {
    ref.onDispose(() => _searchTimer?.cancel());
    final raw = await ref.read(keyValueStoreProvider).getString(_prefsKey);
    if (raw == null) return const CatalogQuery();
    try {
      return _fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      // Preferencia corrupta: se empieza limpio en lugar de fallar.
      return const CatalogQuery();
    }
  }

  // Cada tecla cancela el temporizador anterior; solo el último se cumple.
  void onSearchChanged(String text) {
    _searchTimer?.cancel();
    _searchTimer = Timer(debounce, () => _apply((q) => q.withSearch(text)));
  }

  void setType(String? type) => _apply((q) => q.withType(type));

  void setGeneration(int? generation) =>
      _apply((q) => q.withGeneration(generation));

  void setSort(CatalogSort sort) => _apply((q) => q.withSort(sort));

  void clear() {
    // Una búsqueda pendiente no debe reaplicarse después de limpiar.
    _searchTimer?.cancel();
    _apply((q) => q.cleared());
  }

  Future<void> _apply(CatalogQuery Function(CatalogQuery) change) async {
    final current = state.value;
    if (current == null) return;
    final next = change(current);
    if (next == current) return;
    state = AsyncData(next);
    await ref
        .read(keyValueStoreProvider)
        .setString(_prefsKey, jsonEncode(_toJson(next)));
  }
}

final catalogQueryProvider =
    AsyncNotifierProvider<CatalogQueryController, CatalogQuery>(
      CatalogQueryController.new,
    );
