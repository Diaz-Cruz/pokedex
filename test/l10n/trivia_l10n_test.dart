import 'dart:convert';
import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/l10n/app_localizations.dart';

void main() {
  test('plurales en español e inglés', () {
    final es = lookupAppLocalizations(const Locale('es'));
    final en = lookupAppLocalizations(const Locale('en'));

    expect(es.triviaSecondsLeft(1), 'Queda 1 segundo');
    expect(es.triviaSecondsLeft(7), 'Quedan 7 segundos');
    expect(en.triviaSecondsLeft(1), '1 second left');
    expect(en.triviaSecondsLeft(7), '7 seconds left');
    expect(es.triviaWhoIsThis, '¿Quién es este Pokémon?');
    expect(en.triviaWhoIsThis, "Who's that Pokémon?");
  });

  test('los textos con datos los colocan en los dos idiomas', () {
    final es = lookupAppLocalizations(const Locale('es'));
    final en = lookupAppLocalizations(const Locale('en'));

    expect(es.triviaNotEnough(20, 3), contains('al menos 20'));
    expect(es.triviaNotEnough(20, 3), contains('tienes 3'));
    expect(en.triviaNotEnough(20, 3), contains('at least 20'));
    expect(es.triviaWrong('Pikachu'), 'No. Era Pikachu');
    expect(en.triviaWrong('Pikachu'), 'No. It was Pikachu');
  });

  test('el inglés tiene todas las claves del español', () {
    Set<String> keys(String file) =>
        (jsonDecode(File('lib/l10n/$file').readAsStringSync())
                as Map<String, dynamic>)
            .keys
            .where((k) => !k.startsWith('@'))
            .toSet();

    expect(keys('app_en.arb'), keys('app_es.arb'));
  });
}
