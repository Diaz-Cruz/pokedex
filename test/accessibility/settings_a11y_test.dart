import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/core/ui/app_theme.dart';
import 'package:pokedex/features/settings/presentation/screens/settings_screen.dart';

Widget harness({
  double textScale = 1,
  Brightness brightness = Brightness.light,
}) => ProviderScope(
  child: MaterialApp(
    theme: buildTheme(brightness),
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(
        context,
      ).copyWith(textScaler: TextScaler.linear(textScale)),
      child: child!,
    ),
    home: const SettingsScreen(),
  ),
);

void main() {
  for (final brightness in Brightness.values) {
    testWidgets('ajustes (${brightness.name}): táctiles, etiquetas y '
        'contraste', (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(harness(brightness: brightness));
      await tester.pump();

      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      semantics.dispose();
    });
  }

  testWidgets('ajustes con el texto al 200 %: nada se desborda', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 700);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(harness(textScale: 2));
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.text('Simular API caída'), findsOneWidget);
  });

  testWidgets('en pantalla ancha el contenido no se estira', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1400, 800);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(harness());
    await tester.pump();

    expect(tester.getSize(find.byType(ListView)).width, 720);
  });
}
