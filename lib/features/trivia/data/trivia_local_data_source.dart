import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../domain/trivia.dart';

class TriviaLocalDataSource {
  TriviaLocalDataSource(this._db);

  final AppDatabase _db;

  Future<List<PokemonRow>> catalogRows() => (_db.select(
    _db.pokemonTable,
  )..where((p) => p.isDefault.equals(true))).get();

  // La partida y sus respuestas, o nada.
  Future<void> saveGame(TriviaGameResult r) => _db.transaction(() async {
    final resultId = await _db
        .into(_db.triviaResultTable)
        .insert(
          TriviaResultTableCompanion.insert(
            score: r.score,
            correctAnswers: r.correctAnswers,
            totalQuestions: r.totalQuestions,
            playedAt: r.playedAt,
          ),
        );
    await _db.batch(
      (b) => b.insertAll(_db.triviaAnswerTable, [
        for (final a in r.answers)
          TriviaAnswerTableCompanion.insert(
            triviaResultId: resultId,
            pokemonId: a.pokemonId,
            correct: a.correct,
          ),
      ]),
    );
  });

  // A igual puntuación, primero la partida más antigua.
  Stream<List<TriviaResultRow>> watchRanking(int limit) =>
      (_db.select(_db.triviaResultTable)
            ..orderBy([
              (t) => OrderingTerm.desc(t.score),
              (t) => OrderingTerm.asc(t.playedAt),
            ])
            ..limit(limit))
          .watch();

  static const _statsSql = '''
    SELECT COUNT(*) AS games,
           COALESCE(MAX(score), 0) AS best,
           COALESCE(SUM(correct_answers), 0) AS correct,
           COALESCE(SUM(CASE WHEN correct_answers = total_questions
                             THEN 1 ELSE 0 END), 0) AS perfect
    FROM trivia_results''';

  // readsFrom hace observable la consulta escrita a mano: cada partida
  // guardada vuelve a emitir las estadísticas.
  Selectable<TriviaStats> _stats() => _db
      .customSelect(_statsSql, readsFrom: {_db.triviaResultTable})
      .map(
        (row) => TriviaStats(
          gamesPlayed: row.read<int>('games'),
          bestScore: row.read<int>('best'),
          totalCorrect: row.read<int>('correct'),
          perfectGames: row.read<int>('perfect'),
        ),
      );

  Stream<TriviaStats> watchStats() => _stats().watchSingle();

  Future<TriviaStats> currentStats() => _stats().getSingle();
}

final triviaLocalDataSourceProvider = Provider<TriviaLocalDataSource>(
  (ref) => TriviaLocalDataSource(ref.watch(appDatabaseProvider)),
);
