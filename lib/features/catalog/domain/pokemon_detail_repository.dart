import 'pokemon_detail.dart';

abstract interface class PokemonDetailRepository {
  // Emite null mientras el detalle no se haya descargado.
  Stream<PokemonDetail?> watchDetail(int id);

  Stream<List<PokemonMove>> watchMoves(
    int id, {
    required String versionGroup,
    required String method,
    required bool orderByLevel,
  });

  // La versión más reciente primero.
  Stream<List<String>> watchVersionGroups(int id);

  // Descarga el detalle si falta o tiene más de 24 h, y lo restaura si fue
  // alterado en la base. Lanza un Failure.
  Future<void> refreshDetail(int id, {bool force = false});
}
