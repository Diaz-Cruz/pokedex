import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/connectivity/network_status.dart';
import '../../../../core/connectivity/network_status_controller.dart';
import '../../domain/trivia.dart';
import 'trivia_providers.dart';

sealed class TriviaState {
  const TriviaState();
}

final class TriviaIdle extends TriviaState {
  const TriviaIdle();
}

final class TriviaPreparing extends TriviaState {
  const TriviaPreparing();
}

final class TriviaNotEnough extends TriviaState {
  const TriviaNotEnough(this.available);
  final int available;
}

final class TriviaPlaying extends TriviaState {
  const TriviaPlaying({
    required this.questions,
    required this.index,
    required this.score,
    required this.secondsLeft,
    required this.answers,
    this.chosen,
    this.timedOut = false,
  });

  final List<TriviaQuestion> questions;
  final int index;
  final int score;
  final int secondsLeft;
  final List<TriviaAnswer> answers;
  // null mientras no se responde.
  final String? chosen;
  final bool timedOut;

  TriviaQuestion get current => questions[index];
  bool get revealed => chosen != null || timedOut;

  TriviaPlaying copyWith({
    int? score,
    int? secondsLeft,
    List<TriviaAnswer>? answers,
    String? chosen,
    bool? timedOut,
  }) => TriviaPlaying(
    questions: questions,
    index: index,
    score: score ?? this.score,
    secondsLeft: secondsLeft ?? this.secondsLeft,
    answers: answers ?? this.answers,
    chosen: chosen ?? this.chosen,
    timedOut: timedOut ?? this.timedOut,
  );
}

final class TriviaFinished extends TriviaState {
  const TriviaFinished(this.result, this.unlocked, {this.saved = true});
  final TriviaGameResult result;
  final Set<Achievement> unlocked;
  final bool saved;
}

// Un provider para que las pruebas pongan uno con semilla fija.
final triviaRandomProvider = Provider<Random>((ref) => Random());

class TriviaController extends Notifier<TriviaState> {
  static const revealPause = Duration(milliseconds: 1500);

  // _ticker descuenta los segundos; _next espera mostrando la respuesta
  // antes de pasar a la siguiente pregunta.
  Timer? _ticker;
  Timer? _next;

  @override
  TriviaState build() {
    ref.onDispose(_cancelTimers);
    return const TriviaIdle();
  }

  Future<void> start() async {
    // Dos toques seguidos no preparan dos partidas a la vez.
    if (state is TriviaPreparing) return;
    _cancelTimers();
    state = const TriviaPreparing();
    final canDownload = ref.read(networkStatusProvider) == NetworkStatus.online;
    final TriviaPool pool;
    try {
      pool = await ref
          .read(triviaRepositoryProvider)
          .loadPool(canDownload: canDownload);
    } catch (e) {
      debugPrint('[trivia] no se pudo preparar la partida: $e');
      if (ref.mounted) state = const TriviaNotEnough(0);
      return;
    }
    // Si mientras tanto se abandonó, no se arranca nada.
    if (!ref.mounted || state is! TriviaPreparing) return;
    if (!pool.isEnough) {
      state = TriviaNotEnough(pool.withImage.length);
      return;
    }
    state = TriviaPlaying(
      questions: buildQuestions(pool, ref.read(triviaRandomProvider)),
      index: 0,
      score: 0,
      secondsLeft: TriviaRules.secondsPerQuestion,
      answers: const [],
    );
    _startTicker();
  }

  void answer(String option) {
    final s = state;
    // Un solo intento por pregunta: si ya se reveló, el toque no cuenta.
    if (s is! TriviaPlaying || s.revealed) return;
    _ticker?.cancel();
    final correct = option == s.current.answer.name;
    state = s.copyWith(
      chosen: option,
      score:
          s.score +
          TriviaRules.pointsFor(correct: correct, secondsLeft: s.secondsLeft),
      answers: [
        ...s.answers,
        TriviaAnswer(s.current.answer.id, correct: correct),
      ],
    );
    _next = Timer(revealPause, _advance);
  }

  void reset() {
    _cancelTimers();
    state = const TriviaIdle();
  }

  void _startTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      final s = state;
      if (s is! TriviaPlaying || s.revealed) return;
      if (s.secondsLeft > 1) {
        state = s.copyWith(secondsLeft: s.secondsLeft - 1);
        return;
      }
      // Se acabó el tiempo: cuenta como fallo.
      _ticker?.cancel();
      state = s.copyWith(
        secondsLeft: 0,
        timedOut: true,
        answers: [
          ...s.answers,
          TriviaAnswer(s.current.answer.id, correct: false),
        ],
      );
      _next = Timer(revealPause, _advance);
    });
  }

  Future<void> _advance() async {
    final s = state;
    if (s is! TriviaPlaying) return;
    if (s.index + 1 < s.questions.length) {
      state = TriviaPlaying(
        questions: s.questions,
        index: s.index + 1,
        score: s.score,
        secondsLeft: TriviaRules.secondsPerQuestion,
        answers: s.answers,
      );
      _startTicker();
      return;
    }

    final result = TriviaGameResult(
      score: s.score,
      correctAnswers: s.answers.where((a) => a.correct).length,
      totalQuestions: s.questions.length,
      playedAt: DateTime.now(),
      answers: s.answers,
    );
    final repo = ref.read(triviaRepositoryProvider);
    var unlocked = <Achievement>{};
    var saved = true;
    // Si guardar falla, la partida igual termina con su puntuación: dejar al
    // usuario atascado en la última pregunta sería peor.
    try {
      final before = await repo.currentStats();
      await repo.saveGame(result);
      unlocked = newlyUnlocked(before, await repo.currentStats());
    } catch (e) {
      saved = false;
      debugPrint('[trivia] no se pudo guardar la partida: $e');
    }
    if (ref.mounted && identical(state, s)) {
      state = TriviaFinished(result, unlocked, saved: saved);
    }
  }

  void _cancelTimers() {
    _ticker?.cancel();
    _next?.cancel();
  }
}

final triviaControllerProvider =
    NotifierProvider<TriviaController, TriviaState>(TriviaController.new);
