import '../../domain/pokemon.dart';
import '../datasources/catalog_local_data_source.dart';

extension CatalogEntryRowMapper on CatalogEntryRow {
  Pokemon toEntity() => Pokemon(
    id: pokemon.id,
    name: pokemon.name,
    types: List.unmodifiable(types),
    imageUrl: pokemon.spriteUrl,
  );
}
