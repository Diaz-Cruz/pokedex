import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/trivia.dart';
import '../../domain/trivia_repository.dart';

final triviaRepositoryProvider = Provider<TriviaRepository>(
  (ref) => throw UnimplementedError(
    'triviaRepositoryProvider se configura en main.dart',
  ),
);

final triviaRankingProvider = StreamProvider<List<TriviaGameResult>>(
  (ref) => ref.watch(triviaRepositoryProvider).watchRanking(),
);

final triviaStatsProvider = StreamProvider<TriviaStats>(
  (ref) => ref.watch(triviaRepositoryProvider).watchStats(),
);
