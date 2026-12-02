import 'dart:math';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/core/database/app_database.dart';
import 'package:pokedex/core/error/failure.dart';
import 'package:pokedex/core/images/image_store.dart';
import 'package:pokedex/features/trivia/data/trivia_local_data_source.dart';
import 'package:pokedex/features/trivia/data/trivia_repository_impl.dart';
import 'package:pokedex/features/trivia/domain/trivia.dart';

import '../../../helpers/trivia_fakes.dart';

void main() {
  late AppDatabase db;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    for (var id = 1; id <= 50; id++) {
      await db
          .into(db.pokemonTable)
          .insert(
            PokemonTableCompanion(
              id: Value(id),
              name: Value('p$id'),
              spriteUrl: Value('img/$id'),
              updatedAt: Value(DateTime(2026, 1, 1)),
            ),
          );
    }
  });
  tearDown(() => db.close());

  TriviaRepositoryImpl repo(ImageStore images) => TriviaRepositoryImpl(
    TriviaLocalDataSource(db),
    images,
    random: Random(1),
  );

  Set<String> firstImages(int n) => {for (var i = 1; i <= n; i++) 'img/$i'};

  group('pool de preguntas', () {
    test('sin red, solo cuenta lo guardado', () async {
      final images = FakeImageStore(firstImages(5), reachable: false);

      final pool = await repo(images).loadPool(canDownload: false);

      expect(pool.withImage, hasLength(5));
      expect(pool.isEnough, isFalse);
      expect(pool.allNames, hasLength(50));
    });

    test('con red, descarga hasta tener suficiente', () async {
      final images = FakeImageStore(firstImages(5));

      final pool = await repo(images).loadPool(canDownload: true);

      expect(pool.isEnough, isTrue);
      expect(pool.withImage, hasLength(30));
      // Solo las que faltaban, ni una más.
      expect(images.downloaded, hasLength(25));
      expect({for (final c in pool.withImage) c.id}, hasLength(30));
    });

    test('con todo guardado no descarga nada', () async {
      final images = FakeImageStore(firstImages(50));

      final pool = await repo(images).loadPool(canDownload: true);

      expect(pool.withImage, hasLength(30));
      expect(images.downloaded, isEmpty);
    });

    test('si las descargas fallan, queda lo que había', () async {
      final images = FakeImageStore(firstImages(5), reachable: false);

      final pool = await repo(images).loadPool(canDownload: true);

      expect(pool.withImage, hasLength(5));
      expect(pool.isEnough, isFalse);
    });

    test('un Pokémon sin imagen nunca es pregunta, pero sí opción', () async {
      await db
          .into(db.pokemonTable)
          .insert(
            PokemonTableCompanion(
              id: const Value(99),
              name: const Value('sin-imagen'),
              updatedAt: Value(DateTime(2026, 1, 1)),
            ),
          );
      final images = FakeImageStore(firstImages(50));

      final pool = await repo(images).loadPool(canDownload: true);

      expect(pool.withImage.map((c) => c.id), isNot(contains(99)));
      expect(pool.allNames, contains('sin-imagen'));
    });
  });

  group('resultados', () {
    test('las estadísticas salen de los resultados guardados', () async {
      final r = repo(FakeImageStore({}));
      expect(await r.currentStats(), const TriviaStats());

      await r.saveGame(
        TriviaGameResult(
          score: 2000,
          correctAnswers: 10,
          totalQuestions: 10,
          playedAt: DateTime(2026, 1, 1),
          answers: const [TriviaAnswer(1, correct: true)],
        ),
      );
      await r.saveGame(
        TriviaGameResult(
          score: 700,
          correctAnswers: 6,
          totalQuestions: 10,
          playedAt: DateTime(2026, 1, 2),
        ),
      );

      expect(
        await r.currentStats(),
        const TriviaStats(
          gamesPlayed: 2,
          bestScore: 2000,
          totalCorrect: 16,
          perfectGames: 1,
        ),
      );
      expect((await r.watchRanking().first).map((g) => g.score), [2000, 700]);
      expect(await db.select(db.triviaAnswerTable).get(), hasLength(1));
    });

    test('el ranking se queda con las 10 mejores', () async {
      final r = repo(FakeImageStore({}));
      for (var i = 1; i <= 12; i++) {
        await r.saveGame(
          TriviaGameResult(
            score: i * 100,
            correctAnswers: 1,
            totalQuestions: 10,
            playedAt: DateTime(2026, 1, i),
          ),
        );
      }

      final ranking = await r.watchRanking().first;

      expect(ranking, hasLength(10));
      expect(ranking.first.score, 1200);
      expect(ranking.last.score, 300);
    });

    test(
      'si una respuesta no se puede guardar, no se guarda la partida',
      () async {
        final r = repo(FakeImageStore({}));

        // El Pokémon 999 no existe: la clave foránea rechaza la respuesta.
        await expectLater(
          r.saveGame(
            TriviaGameResult(
              score: 100,
              correctAnswers: 1,
              totalQuestions: 10,
              playedAt: DateTime(2026, 1, 1),
              answers: const [TriviaAnswer(999, correct: true)],
            ),
          ),
          throwsA(isA<Failure>()),
        );
        expect(await r.currentStats(), const TriviaStats());
      },
    );

    test('guardar una partida vuelve a emitir las estadísticas', () async {
      final r = repo(FakeImageStore({}));
      final games = <int>[];
      final sub = r.watchStats().listen((s) => games.add(s.gamesPlayed));
      await pumpEventQueue();

      await r.saveGame(
        TriviaGameResult(
          score: 100,
          correctAnswers: 1,
          totalQuestions: 10,
          playedAt: DateTime(2026, 1, 1),
        ),
      );
      await pumpEventQueue();
      await sub.cancel();

      expect(games, [0, 1]);
    });
  });
}
