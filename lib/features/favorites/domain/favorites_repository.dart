import '../../catalog/domain/pokemon.dart';

abstract interface class FavoritesRepository {
  Stream<bool> watchIsFavorite(int pokemonId);

  // El más reciente primero.
  Stream<List<Pokemon>> watchFavorites();

  // Para marcar los corazones en el catálogo.
  Stream<Set<int>> watchFavoriteIds();

  // Lo agrega si no es favorito; lo quita si lo es. Lanza un Failure.
  Future<void> toggle(int pokemonId);
}
