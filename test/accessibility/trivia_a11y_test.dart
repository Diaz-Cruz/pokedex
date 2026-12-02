import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/core/connectivity/connectivity_monitor.dart';
import 'package:pokedex/core/connectivity/network_status.dart';
import 'package:pokedex/core/storage/key_value_store.dart';
import 'package:pokedex/core/ui/app_theme.dart';
import 'package:pokedex/features/trivia/domain/trivia.dart';
import 'package:pokedex/features/trivia/presentation/providers/trivia_providers.dart';
import 'package:pokedex/features/trivia/presentation/screens/trivia_screen.dart';
import 'package:pokedex/l10n/app_localizations.dart';

import '../helpers/in_memory_store.dart';
import '../helpers/trivia_fakes.dart';

class _SilentMonitor implements ConnectivityMonitor {
  @override
  Stream<NetworkStatus> watch() => const Stream.empty();
}

// Una partida guardada: hay un logro con trofeo y cuatro con candado.
Widget harness({
  double textScale = 1,
  Brightness brightness = Brightness.light,
}) {
  final repo = FakeTriviaRepository()
    ..saved.add(
      TriviaGameResult(
        score: 830,
        correctAnswers: 4,
        totalQuestions: 10,
        playedAt: DateTime(2026, 12, 2),
      ),
    );
  return ProviderScope(
    overrides: [
      triviaRepositoryProvider.overrideWithValue(repo),
      keyValueStoreProvider.overrideWithValue(InMemoryStore()),
      connectivityMonitorProvider.overrideWithValue(_SilentMonitor()),
    ],
    child: MaterialApp(
      theme: buildTheme(brightness),
      locale: const Locale('es'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: const [Locale('es'), Locale('en')],
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: const TriviaScreen(),
    ),
  );
}

Future<void> expectAccessible(WidgetTester tester) async {
  await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
  await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  await expectLater(tester, meetsGuideline(textContrastGuideline));
}

void main() {
  // Las imágenes de las preguntas pasan por la caché en disco, que en las
  // pruebas no existe: con una carpeta temporal cada una cae en su respaldo.
  setUpAll(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (call) async => Directory.systemTemp.createTempSync('a11y').path,
        );
  });

  for (final brightness in Brightness.values) {
    testWidgets('trivia (${brightness.name}): inicio y pregunta accesibles', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(420, 2000);
      addTearDown(tester.view.reset);
      final semantics = tester.ensureSemantics();

      await tester.pumpWidget(harness(brightness: brightness));
      await tester.pumpAndSettle();
      expect(find.text('830 puntos · 4/10'), findsOneWidget);
      await expectAccessible(tester);

      await tester.tap(find.text('Jugar'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Pregunta 1 de 10'), findsOneWidget);
      await expectAccessible(tester);

      // Abandona para que no queden relojes en marcha.
      await tester.tap(find.byTooltip('Abandonar la partida'));
      await tester.pump();
      semantics.dispose();
    });
  }

  testWidgets('trivia con el texto al 200 %: nada se desborda', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 760);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(harness(textScale: 2));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.ensureVisible(find.text('Jugar'));
    await tester.pump();
    await tester.tap(find.text('Jugar'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(tester.takeException(), isNull);
    expect(find.text('Pregunta 1 de 10'), findsOneWidget);

    await tester.tap(find.byTooltip('Abandonar la partida'));
    await tester.pump();
  });
}
