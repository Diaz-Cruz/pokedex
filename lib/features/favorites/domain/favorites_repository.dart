abstract interface class FavoritesRepository {
  Stream<bool> watchIsFavorite(int pokemonId);

  // Lo agrega si no es favorito; lo quita si lo es. Lanza un Failure.
  Future<void> toggle(int pokemonId);
}
