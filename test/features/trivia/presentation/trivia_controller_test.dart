import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/core/connectivity/connectivity_monitor.dart';
import 'package:pokedex/core/connectivity/network_status.dart';
import 'package:pokedex/core/connectivity/network_status_controller.dart';
import 'package:pokedex/features/trivia/domain/trivia.dart';
import 'package:pokedex/features/trivia/presentation/providers/trivia_controller.dart';
import 'package:pokedex/features/trivia/presentation/providers/trivia_providers.dart';

import '../../../helpers/trivia_fakes.dart';

class FakeMonitor implements ConnectivityMonitor {
  final raw = StreamController<NetworkStatus>();

  @override
  Stream<NetworkStatus> watch() => raw.stream;
}

typedef Game = ({
  ProviderContainer container,
  FakeTriviaRepository repo,
  FakeMonitor monitor,
});

Game game({FakeTriviaRepository? repo}) {
  final fake = repo ?? FakeTriviaRepository();
  final monitor = FakeMonitor();
  final container = ProviderContainer.test(
    overrides: [
      triviaRepositoryProvider.overrideWithValue(fake),
      triviaRandomProvider.overrideWithValue(Random(1)),
      connectivityMonitorProvider.overrideWithValue(monitor),
    ],
  );
  container.listen(networkStatusProvider, (_, _) {});
  container.listen(triviaControllerProvider, (_, _) {});
  return (container: container, repo: fake, monitor: monitor);
}

extension on Game {
  TriviaController get controller =>
      container.read(triviaControllerProvider.notifier);
  TriviaState get state => container.read(triviaControllerProvider);
  TriviaPlaying get playing => state as TriviaPlaying;
}

void main() {
  testWidgets('acertar con 12 segundos de sobra da 220 puntos', (tester) async {
    final g = game();
    await g.controller.start();

    await tester.pump(const Duration(seconds: 3));
    expect(g.playing.secondsLeft, 12);
    g.controller.answer(g.playing.current.answer.name);

    expect(g.playing.score, 220);
    expect(g.playing.revealed, isTrue);
    expect(g.playing.answers.single.correct, isTrue);

    // Responder congela el reloj.
    await tester.pump(const Duration(seconds: 1));
    expect(g.playing.secondsLeft, 12);

    // Tras la pausa llega la siguiente, con el reloj lleno.
    await tester.pump(const Duration(milliseconds: 500));
    expect(g.playing.index, 1);
    expect(g.playing.secondsLeft, TriviaRules.secondsPerQuestion);
    expect(g.playing.revealed, isFalse);
    g.controller.reset();
  });

  testWidgets('15 segundos sin responder cuentan como fallo', (tester) async {
    final g = game();
    await g.controller.start();

    await tester.pump(const Duration(seconds: 15));

    expect(g.playing.timedOut, isTrue);
    expect(g.playing.secondsLeft, 0);
    expect(g.playing.score, 0);
    expect(g.playing.answers.single.correct, isFalse);

    // Responder tarde ya no cuenta.
    g.controller.answer(g.playing.current.answer.name);
    expect(g.playing.score, 0);
    expect(g.playing.answers, hasLength(1));
    g.controller.reset();
  });

  testWidgets('fallar no da puntos y solo vale el primer toque', (
    tester,
  ) async {
    final g = game();
    await g.controller.start();
    final q = g.playing.current;
    final wrong = q.options.firstWhere((o) => o != q.answer.name);

    g.controller.answer(wrong);
    g.controller.answer(q.answer.name);

    expect(g.playing.score, 0);
    expect(g.playing.chosen, wrong);
    expect(g.playing.answers.single.correct, isFalse);
    g.controller.reset();
  });

  testWidgets('la partida completa se guarda y celebra los logros nuevos', (
    tester,
  ) async {
    final g = game();
    await g.controller.start();

    for (var i = 0; i < TriviaRules.questionsPerGame; i++) {
      g.controller.answer(g.playing.current.answer.name);
      await tester.pump(TriviaController.revealPause);
    }
    await tester.pump();

    final finished = g.state as TriviaFinished;
    expect(finished.result.correctAnswers, 10);
    expect(finished.result.score, 2500);
    expect(finished.saved, isTrue);
    expect(finished.unlocked, {
      Achievement.firstGame,
      Achievement.sharpEye,
      Achievement.perfect,
    });
    expect(g.repo.saved.single.answers, hasLength(10));
  });

  testWidgets('si guardar falla, la partida termina igual', (tester) async {
    final g = game(repo: FakeTriviaRepository(failOnSave: true));
    await g.controller.start();

    for (var i = 0; i < TriviaRules.questionsPerGame; i++) {
      g.controller.answer(g.playing.current.answer.name);
      await tester.pump(TriviaController.revealPause);
    }
    await tester.pump();

    final finished = g.state as TriviaFinished;
    expect(finished.result.score, 2500);
    expect(finished.saved, isFalse);
    expect(finished.unlocked, isEmpty);
  });

  testWidgets('con menos de 20 imágenes no hay partida', (tester) async {
    final g = game(repo: FakeTriviaRepository(withImage: 7));

    await g.controller.start();

    expect(g.state, isA<TriviaNotEnough>());
    expect((g.state as TriviaNotEnough).available, 7);
  });

  testWidgets('solo descarga imágenes si hay conexión', (tester) async {
    final g = game();

    await g.controller.start();
    g.controller.reset();
    g.monitor.raw.add(NetworkStatus.online);
    await tester.pump();
    await g.controller.start();
    g.controller.reset();

    expect(g.repo.canDownloadCalls, [false, true]);
  });

  testWidgets('dos toques en Jugar preparan una sola partida', (tester) async {
    final repo = FakeTriviaRepository()..gate = Completer<void>();
    final g = game(repo: repo);

    final first = g.controller.start();
    final second = g.controller.start();
    repo.gate!.complete();
    await first;
    await second;

    expect(repo.canDownloadCalls, hasLength(1));
    await tester.pump(const Duration(seconds: 2));
    expect(g.playing.secondsLeft, 13);
    g.controller.reset();
  });

  testWidgets('abandonar para el reloj y vuelve al inicio', (tester) async {
    final g = game();
    await g.controller.start();

    g.controller.reset();
    await tester.pump(const Duration(seconds: 20));

    expect(g.state, isA<TriviaIdle>());
    expect(g.repo.saved, isEmpty);
  });
}
