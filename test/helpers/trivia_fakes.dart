import 'dart:async';

import 'package:pokedex/core/error/failure.dart';
import 'package:pokedex/core/images/image_store.dart';
import 'package:pokedex/features/trivia/domain/trivia.dart';
import 'package:pokedex/features/trivia/domain/trivia_repository.dart';

class FakeImageStore implements ImageStore {
  FakeImageStore(this.stored, {this.reachable = true});

  final Set<String> stored;
  final bool reachable;
  final downloaded = <String>[];

  @override
  Future<bool> isStored(String url) async => stored.contains(url);

  @override
  Future<bool> download(String url) async {
    if (!reachable) return false;
    downloaded.add(url);
    stored.add(url);
    return true;
  }
}

// Repositorio en memoria: un pool con [withImage] Pokémon y las partidas
// guardadas en una lista.
class FakeTriviaRepository implements TriviaRepository {
  FakeTriviaRepository({this.withImage = 30, this.failOnSave = false});

  final int withImage;
  final bool failOnSave;
  final saved = <TriviaGameResult>[];
  final canDownloadCalls = <bool>[];
  // Si no es null, loadPool espera a que se complete.
  Completer<void>? gate;

  @override
  Future<TriviaPool> loadPool({required bool canDownload}) async {
    canDownloadCalls.add(canDownload);
    await gate?.future;
    return TriviaPool(
      withImage: [
        for (var i = 1; i <= withImage; i++)
          TriviaCandidate(id: i, name: 'p$i', imageUrl: 'img/$i'),
      ],
      allNames: [for (var i = 1; i <= 100; i++) 'p$i'],
    );
  }

  @override
  Future<void> saveGame(TriviaGameResult result) async {
    if (failOnSave) throw const UnexpectedFailure('disco lleno');
    saved.add(result);
  }

  @override
  Future<TriviaStats> currentStats() async => TriviaStats(
    gamesPlayed: saved.length,
    bestScore: saved.fold(0, (best, g) => g.score > best ? g.score : best),
    totalCorrect: saved.fold(0, (sum, g) => sum + g.correctAnswers),
    perfectGames: saved
        .where((g) => g.correctAnswers == g.totalQuestions)
        .length,
  );

  @override
  Stream<TriviaStats> watchStats() => Stream.fromFuture(currentStats());

  @override
  Stream<List<TriviaGameResult>> watchRanking({int limit = 10}) =>
      Stream.value([...saved]);
}
