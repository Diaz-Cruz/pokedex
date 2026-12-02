import 'trivia.dart';

abstract interface class TriviaRepository {
  // Pokémon con imagen en el teléfono. Con [canDownload] descarga las que
  // falten para poder jugar.
  Future<TriviaPool> loadPool({required bool canDownload});

  Future<void> saveGame(TriviaGameResult result);

  Stream<List<TriviaGameResult>> watchRanking({int limit = 10});

  Stream<TriviaStats> watchStats();

  Future<TriviaStats> currentStats();
}
