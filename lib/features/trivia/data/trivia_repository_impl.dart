import 'dart:math';

import '../../../core/error/failure_mapper.dart';
import '../../../core/images/image_store.dart';
import '../domain/trivia.dart';
import '../domain/trivia_repository.dart';
import 'trivia_local_data_source.dart';

class TriviaRepositoryImpl implements TriviaRepository {
  TriviaRepositoryImpl(this._local, this._images, {Random? random})
    : _random = random ?? Random();

  final TriviaLocalDataSource _local;
  final ImageStore _images;
  final Random _random;

  // Más que el mínimo, para que las partidas varíen.
  static const _target = 30;
  static const _parallelDownloads = 6;

  @override
  Future<TriviaPool> loadPool({required bool canDownload}) async {
    final rows = await _local.catalogRows();
    final shuffled = [
      for (final r in rows)
        if (r.spriteUrl case final url?)
          TriviaCandidate(id: r.id, name: r.name, imageUrl: url),
    ]..shuffle(_random);

    // Se para en cuanto hay suficientes: no revisa las 1 025 imágenes.
    final withImage = <TriviaCandidate>[];
    final missing = <TriviaCandidate>[];
    for (final c in shuffled) {
      if (withImage.length >= _target) break;
      if (await _images.isStored(c.imageUrl)) {
        withImage.add(c);
      } else if (missing.length < _target) {
        missing.add(c);
      }
    }

    // Con red se completa descargando. Las imágenes vienen de GitHub, no de
    // PokeAPI: no gastan su límite. Van por tandas para no esperar una a una.
    if (canDownload) {
      var next = 0;
      while (next < missing.length && withImage.length < _target) {
        final wanted = min(_parallelDownloads, _target - withImage.length);
        final batch = missing.skip(next).take(wanted).toList();
        next += batch.length;
        final done = await Future.wait([
          for (final c in batch) _images.download(c.imageUrl),
        ]);
        for (var j = 0; j < batch.length; j++) {
          if (done[j]) withImage.add(batch[j]);
        }
      }
    }

    return TriviaPool(
      withImage: withImage,
      allNames: [for (final r in rows) r.name],
    );
  }

  @override
  Future<void> saveGame(TriviaGameResult result) async {
    try {
      await _local.saveGame(result);
    } catch (e) {
      throw toFailure(e);
    }
  }

  @override
  Stream<List<TriviaGameResult>> watchRanking({int limit = 10}) => _local
      .watchRanking(limit)
      .map(
        (rows) => [
          for (final r in rows)
            TriviaGameResult(
              score: r.score,
              correctAnswers: r.correctAnswers,
              totalQuestions: r.totalQuestions,
              playedAt: r.playedAt,
            ),
        ],
      );

  @override
  Stream<TriviaStats> watchStats() => _local.watchStats();

  @override
  Future<TriviaStats> currentStats() => _local.currentStats();
}
