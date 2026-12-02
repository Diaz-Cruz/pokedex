import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/core/ui/app_theme.dart';
import 'package:pokedex/core/ui/entrance.dart';
import 'package:pokedex/features/catalog/presentation/format/type_colors.dart';
import 'package:pokedex/features/catalog/presentation/widgets/type_chip.dart';
import 'package:pokedex/features/catalog/presentation/widgets/type_icon.dart';

void main() {
  test('cada tipo tiene su icono dentro de la app, y su licencia', () {
    for (final type in typeColors.keys) {
      final file = File('assets/types/$type.svg');
      expect(file.existsSync(), isTrue, reason: type);
      // flutter_svg no entiende hojas de estilo: los colores van en línea.
      expect(file.readAsStringSync(), isNot(contains('<style')), reason: type);
    }
    expect(File('assets/types/LICENSE').existsSync(), isTrue);
    expect(File('assets/fonts/Outfit-Regular.ttf').existsSync(), isTrue);
    expect(File('assets/fonts/OFL.txt').existsSync(), isTrue);
  });

  testWidgets('los 18 iconos se dibujan sin error', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(Brightness.light),
        home: Scaffold(
          body: Wrap(children: [for (final t in typeColors.keys) TypeChip(t)]),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(TypeIcon), findsNWidgets(18));
    expect(find.text('Fire'), findsOneWidget);
  });

  testWidgets('un tipo desconocido no rompe: sale el nombre sin icono', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: TypeChip('stellar'))),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Stellar'), findsOneWidget);
  });

  testWidgets('la entrada anima, salvo con «quitar animaciones»', (
    tester,
  ) async {
    // Sin MaterialApp: sus rutas traen transiciones propias y aquí solo se
    // cuenta la de la entrada.
    Widget host({required bool reduced}) => Directionality(
      textDirection: TextDirection.ltr,
      child: MediaQuery(
        data: MediaQueryData(disableAnimations: reduced),
        child: Builder(
          builder: (context) => entrance(context, const Text('hola'), index: 2),
        ),
      ),
    );

    await tester.pumpWidget(host(reduced: false));
    expect(find.byType(SlideTransition), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('hola'), findsOneWidget);

    await tester.pumpWidget(host(reduced: true));
    await tester.pump();
    expect(find.byType(SlideTransition), findsNothing);
    expect(find.text('hola'), findsOneWidget);
  });
}
