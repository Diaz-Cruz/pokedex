import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/storage/key_value_store.dart';

const _key = 'trivia_locale';

// Idioma elegido para la trivia. Sin elección, español: es el idioma del
// resto de la app, sea cual sea el del teléfono.
class TriviaLanguageController extends AsyncNotifier<Locale> {
  @override
  Future<Locale> build() async {
    final code = await ref.read(keyValueStoreProvider).getString(_key);
    return Locale(code ?? 'es');
  }

  Future<void> set(Locale locale) async {
    state = AsyncData(locale);
    await ref.read(keyValueStoreProvider).setString(_key, locale.languageCode);
  }
}

final triviaLanguageProvider =
    AsyncNotifierProvider<TriviaLanguageController, Locale>(
      TriviaLanguageController.new,
    );
