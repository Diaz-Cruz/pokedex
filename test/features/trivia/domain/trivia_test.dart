import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/features/trivia/domain/trivia.dart';

TriviaPool pool(int withImage, {int total = 100}) => TriviaPool(
  withImage: [
    for (var i = 1; i <= withImage; i++)
      TriviaCandidate(id: i, name: 'p$i', imageUrl: 'img/$i'),
  ],
  allNames: [for (var i = 1; i <= total; i++) 'p$i'],
);

void main() {
  test('puntos: 100 por acierto + 10 por segundo sobrante; 0 si falla', () {
    expect(TriviaRules.pointsFor(correct: true, secondsLeft: 12), 220);
    expect(TriviaRules.pointsFor(correct: true, secondsLeft: 0), 100);
    expect(TriviaRules.pointsFor(correct: false, secondsLeft: 12), 0);
  });

  test('10 preguntas, sin repetir, con 4 opciones distintas que incluyen la '
      'respuesta', () {
    final questions = buildQuestions(pool(30), Random(7));

    expect(questions, hasLength(10));
    expect({for (final q in questions) q.answer.id}, hasLength(10));
    for (final q in questions) {
      expect(q.options, hasLength(4));
      expect(q.options.toSet(), hasLength(4));
      expect(q.options, contains(q.answer.name));
    }
  });

  test('la misma semilla da la misma partida', () {
    expect(
      buildQuestions(pool(30), Random(7)),
      buildQuestions(pool(30), Random(7)),
    );
  });

  test('el umbral offline se cuenta en Pokémon con imagen', () {
    expect(pool(19, total: 1025).isEnough, isFalse);
    expect(pool(20).isEnough, isTrue);
  });

  test('cada logro se desbloquea en su umbral', () {
    const none = TriviaStats();
    for (final a in Achievement.values) {
      expect(a.unlockedBy(none), isFalse, reason: '$a');
    }
    expect(
      Achievement.firstGame.unlockedBy(const TriviaStats(gamesPlayed: 1)),
      isTrue,
    );
    expect(
      Achievement.sharpEye.unlockedBy(const TriviaStats(bestScore: 1499)),
      isFalse,
    );
    expect(
      Achievement.sharpEye.unlockedBy(const TriviaStats(bestScore: 1500)),
      isTrue,
    );
    expect(
      Achievement.perfect.unlockedBy(const TriviaStats(perfectGames: 1)),
      isTrue,
    );
    expect(
      Achievement.regular.unlockedBy(const TriviaStats(gamesPlayed: 10)),
      isTrue,
    );
    expect(
      Achievement.master.unlockedBy(const TriviaStats(totalCorrect: 100)),
      isTrue,
    );
  });

  test('solo se celebran los logros nuevos', () {
    const before = TriviaStats(
      gamesPlayed: 9,
      bestScore: 1600,
      totalCorrect: 80,
    );
    const after = TriviaStats(
      gamesPlayed: 10,
      bestScore: 1600,
      totalCorrect: 89,
    );
    expect(newlyUnlocked(before, after), {Achievement.regular});
  });
}
