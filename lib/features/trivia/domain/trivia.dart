import 'dart:math';

import 'package:equatable/equatable.dart';

// Las reglas del juego. Los mismos valores están documentados en el README.
abstract final class TriviaRules {
  static const questionsPerGame = 10;
  static const optionsPerQuestion = 4;
  static const secondsPerQuestion = 15;
  // Se cuenta en imágenes guardadas: sin imagen no hay silueta.
  static const minPokemonWithImage = 20;

  static int pointsFor({required bool correct, required int secondsLeft}) =>
      correct ? 100 + secondsLeft * 10 : 0;
}

class TriviaCandidate extends Equatable {
  const TriviaCandidate({
    required this.id,
    required this.name,
    required this.imageUrl,
  });

  final int id;
  final String name;
  final String imageUrl;

  @override
  List<Object?> get props => [id, name, imageUrl];
}

class TriviaQuestion extends Equatable {
  const TriviaQuestion({required this.answer, required this.options});

  final TriviaCandidate answer;
  // Incluye answer.name, en orden aleatorio.
  final List<String> options;

  @override
  List<Object?> get props => [answer, options];
}

// Lo que hay disponible para jugar.
class TriviaPool {
  const TriviaPool({required this.withImage, required this.allNames});

  // Pokémon cuya imagen está en el teléfono: de aquí salen las preguntas.
  final List<TriviaCandidate> withImage;
  // Las opciones incorrectas no necesitan imagen.
  final List<String> allNames;

  bool get isEnough => withImage.length >= TriviaRules.minPokemonWithImage;
}

// El azar llega de fuera: con semilla fija las preguntas se repiten y se
// pueden probar.
List<TriviaQuestion> buildQuestions(TriviaPool pool, Random random) {
  final picked = ([
    ...pool.withImage,
  ]..shuffle(random)).take(TriviaRules.questionsPerGame);
  final names = pool.allNames.toSet();
  return [
    for (final c in picked)
      TriviaQuestion(
        answer: c,
        options: [
          c.name,
          ...([
            for (final n in names)
              if (n != c.name) n,
          ]..shuffle(random)).take(TriviaRules.optionsPerQuestion - 1),
        ]..shuffle(random),
      ),
  ];
}

class TriviaAnswer extends Equatable {
  const TriviaAnswer(this.pokemonId, {required this.correct});

  final int pokemonId;
  final bool correct;

  @override
  List<Object?> get props => [pokemonId, correct];
}

class TriviaGameResult extends Equatable {
  const TriviaGameResult({
    required this.score,
    required this.correctAnswers,
    required this.totalQuestions,
    required this.playedAt,
    this.answers = const [],
  });

  final int score;
  final int correctAnswers;
  final int totalQuestions;
  final DateTime playedAt;
  final List<TriviaAnswer> answers;

  @override
  List<Object?> get props => [
    score,
    correctAnswers,
    totalQuestions,
    playedAt,
    answers,
  ];
}

class TriviaStats extends Equatable {
  const TriviaStats({
    this.gamesPlayed = 0,
    this.bestScore = 0,
    this.totalCorrect = 0,
    this.perfectGames = 0,
  });

  final int gamesPlayed;
  final int bestScore;
  final int totalCorrect;
  final int perfectGames;

  @override
  List<Object?> get props => [
    gamesPlayed,
    bestScore,
    totalCorrect,
    perfectGames,
  ];
}

// Los logros no se guardan: se calculan de las estadísticas de las partidas.
enum Achievement {
  firstGame, // jugar 1 partida
  sharpEye, // 1 500 puntos en una partida
  perfect, // acertar todas las preguntas de una partida
  regular, // 10 partidas jugadas
  master; // 100 aciertos en total

  bool unlockedBy(TriviaStats s) => switch (this) {
    Achievement.firstGame => s.gamesPlayed >= 1,
    Achievement.sharpEye => s.bestScore >= 1500,
    Achievement.perfect => s.perfectGames >= 1,
    Achievement.regular => s.gamesPlayed >= 10,
    Achievement.master => s.totalCorrect >= 100,
  };
}

// Los que se ganaron con la última partida, para celebrar solo esos.
Set<Achievement> newlyUnlocked(TriviaStats before, TriviaStats after) => {
  for (final a in Achievement.values)
    if (!a.unlockedBy(before) && a.unlockedBy(after)) a,
};
