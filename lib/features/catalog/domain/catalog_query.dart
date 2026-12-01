import 'package:equatable/equatable.dart';

enum CatalogSort { number, name, statTotal }

// Todo lo que el usuario eligió para ver el catálogo. Inmutable: cambiar un
// filtro crea una consulta nueva.
class CatalogQuery extends Equatable {
  const CatalogQuery({
    this.search = '',
    this.type,
    this.generation,
    this.sort = CatalogSort.number,
  });

  // '' = sin búsqueda.
  final String search;
  // Nombre de tipo de la API; null = todos.
  final String? type;
  // null = todas.
  final int? generation;
  final CatalogSort sort;

  bool get isFiltered =>
      search.isNotEmpty || type != null || generation != null;

  CatalogQuery withSearch(String value) => CatalogQuery(
    search: value.trim(),
    type: type,
    generation: generation,
    sort: sort,
  );

  CatalogQuery withType(String? value) => CatalogQuery(
    search: search,
    type: value,
    generation: generation,
    sort: sort,
  );

  CatalogQuery withGeneration(int? value) =>
      CatalogQuery(search: search, type: type, generation: value, sort: sort);

  CatalogQuery withSort(CatalogSort value) => CatalogQuery(
    search: search,
    type: type,
    generation: generation,
    sort: value,
  );

  // Quita búsqueda y filtros; conserva el orden elegido.
  CatalogQuery cleared() => CatalogQuery(sort: sort);

  @override
  List<Object?> get props => [search, type, generation, sort];
}
