import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/core/connectivity/connectivity_monitor.dart';
import 'package:pokedex/core/connectivity/network_status.dart';
import 'package:pokedex/core/storage/key_value_store.dart';
import 'package:pokedex/features/trivia/domain/trivia.dart';
import 'package:pokedex/features/trivia/presentation/providers/trivia_providers.dart';
import 'package:pokedex/features/trivia/presentation/screens/trivia_screen.dart';
import 'package:pokedex/l10n/app_localizations.dart';

import '../../../helpers/in_memory_store.dart';
import '../../../helpers/trivia_fakes.dart';

class SilentMonitor implements ConnectivityMonitor {
  @override
  Stream<NetworkStatus> watch() => const Stream.empty();
}

Future<void> pumpTrivia(
  WidgetTester tester, {
  required FakeTriviaRepository repo,
  InMemoryStore? store,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        triviaRepositoryProvider.overrideWithValue(repo),
        keyValueStoreProvider.overrideWithValue(store ?? InMemoryStore()),
        connectivityMonitorProvider.overrideWithValue(SilentMonitor()),
      ],
      child: const MaterialApp(
        locale: Locale('es'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: [Locale('es'), Locale('en')],
        home: TriviaScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('sin partidas: estado vacío con la acción de jugar', (
    tester,
  ) async {
    await pumpTrivia(tester, repo: FakeTriviaRepository());

    expect(find.text('¿Quién es este Pokémon?'), findsOneWidget);
    expect(find.text('Jugar'), findsOneWidget);
    expect(find.text('Todavía no has jugado ninguna partida.'), findsOneWidget);
    // Los cinco logros, todos con candado.
    expect(find.byIcon(Icons.lock_outline), findsNWidgets(5));
    expect(find.byIcon(Icons.emoji_events), findsNothing);
  });

  testWidgets('con partidas guardadas: ranking y logros desbloqueados', (
    tester,
  ) async {
    final repo = FakeTriviaRepository()
      ..saved.add(
        TriviaGameResult(
          score: 1850,
          correctAnswers: 9,
          totalQuestions: 10,
          playedAt: DateTime(2026, 11, 30),
        ),
      );
    await pumpTrivia(tester, repo: repo);

    expect(find.text('1850 puntos · 9/10'), findsOneWidget);
    // Primera partida y Buen ojo.
    expect(find.byIcon(Icons.emoji_events), findsNWidgets(2));
    expect(find.byIcon(Icons.lock_outline), findsNWidgets(3));
  });

  testWidgets('EN pasa la trivia al inglés y lo recuerda', (tester) async {
    final store = InMemoryStore();
    await pumpTrivia(tester, repo: FakeTriviaRepository(), store: store);

    await tester.tap(find.text('EN'));
    await tester.pumpAndSettle();

    expect(find.text("Who's that Pokémon?"), findsOneWidget);
    expect(find.text('Play'), findsOneWidget);
    expect(find.text('Living Pokédex'), findsOneWidget);
    expect(find.text('Jugar'), findsNothing);
    expect(store.values['trivia_locale'], 'en');
  });

  testWidgets('arranca en el idioma guardado', (tester) async {
    await pumpTrivia(
      tester,
      repo: FakeTriviaRepository(),
      store: InMemoryStore({'trivia_locale': 'en'}),
    );

    expect(find.text('Play'), findsOneWidget);
  });

  testWidgets('sin imágenes suficientes lo explica y ofrece reintentar', (
    tester,
  ) async {
    await pumpTrivia(tester, repo: FakeTriviaRepository(withImage: 3));

    await tester.tap(find.text('Jugar'));
    await tester.pumpAndSettle();

    expect(find.textContaining('al menos 20'), findsOneWidget);
    expect(find.textContaining('tienes 3'), findsOneWidget);
    expect(find.text('Jugar'), findsOneWidget);
  });
}
