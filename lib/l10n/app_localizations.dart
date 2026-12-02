import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_es.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('es'),
  ];

  /// No description provided for @triviaTitle.
  ///
  /// In es, this message translates to:
  /// **'Trivia'**
  String get triviaTitle;

  /// No description provided for @triviaWhoIsThis.
  ///
  /// In es, this message translates to:
  /// **'¿Quién es este Pokémon?'**
  String get triviaWhoIsThis;

  /// No description provided for @triviaRules.
  ///
  /// In es, this message translates to:
  /// **'{questions} siluetas, {seconds} segundos para cada una. Cada acierto vale 100 puntos, más 10 por cada segundo que sobre.'**
  String triviaRules(int questions, int seconds);

  /// No description provided for @triviaStart.
  ///
  /// In es, this message translates to:
  /// **'Jugar'**
  String get triviaStart;

  /// No description provided for @triviaPreparing.
  ///
  /// In es, this message translates to:
  /// **'Preparando la partida…'**
  String get triviaPreparing;

  /// No description provided for @triviaNotEnough.
  ///
  /// In es, this message translates to:
  /// **'Para jugar sin conexión necesitas al menos {needed} Pokémon con imagen guardada, y tienes {count}. Con conexión, abre algunos Pokémon o pulsa Jugar para descargarlas.'**
  String triviaNotEnough(int needed, int count);

  /// No description provided for @triviaQuestionOf.
  ///
  /// In es, this message translates to:
  /// **'Pregunta {current} de {total}'**
  String triviaQuestionOf(int current, int total);

  /// No description provided for @triviaSecondsLeft.
  ///
  /// In es, this message translates to:
  /// **'{seconds, plural, =1{Queda 1 segundo} other{Quedan {seconds} segundos}}'**
  String triviaSecondsLeft(int seconds);

  /// No description provided for @triviaScore.
  ///
  /// In es, this message translates to:
  /// **'Puntos: {score}'**
  String triviaScore(int score);

  /// No description provided for @triviaCorrect.
  ///
  /// In es, this message translates to:
  /// **'¡Correcto!'**
  String get triviaCorrect;

  /// No description provided for @triviaWrong.
  ///
  /// In es, this message translates to:
  /// **'No. Era {name}'**
  String triviaWrong(String name);

  /// No description provided for @triviaTimeUp.
  ///
  /// In es, this message translates to:
  /// **'Se acabó el tiempo. Era {name}'**
  String triviaTimeUp(String name);

  /// No description provided for @triviaSilhouette.
  ///
  /// In es, this message translates to:
  /// **'Silueta de un Pokémon'**
  String get triviaSilhouette;

  /// No description provided for @triviaQuit.
  ///
  /// In es, this message translates to:
  /// **'Abandonar la partida'**
  String get triviaQuit;

  /// No description provided for @triviaResultSummary.
  ///
  /// In es, this message translates to:
  /// **'{correct} de {total} aciertos · {score} puntos'**
  String triviaResultSummary(int correct, int total, int score);

  /// No description provided for @triviaNotSaved.
  ///
  /// In es, this message translates to:
  /// **'No se pudo guardar esta partida.'**
  String get triviaNotSaved;

  /// No description provided for @triviaPlayAgain.
  ///
  /// In es, this message translates to:
  /// **'Jugar otra vez'**
  String get triviaPlayAgain;

  /// No description provided for @triviaRanking.
  ///
  /// In es, this message translates to:
  /// **'Mejores partidas'**
  String get triviaRanking;

  /// No description provided for @triviaRankingEntry.
  ///
  /// In es, this message translates to:
  /// **'{score} puntos · {correct}/{total}'**
  String triviaRankingEntry(int score, int correct, int total);

  /// No description provided for @triviaNoGames.
  ///
  /// In es, this message translates to:
  /// **'Todavía no has jugado ninguna partida.'**
  String get triviaNoGames;

  /// No description provided for @triviaAchievements.
  ///
  /// In es, this message translates to:
  /// **'Logros'**
  String get triviaAchievements;

  /// No description provided for @triviaAchievementUnlocked.
  ///
  /// In es, this message translates to:
  /// **'Desbloqueado'**
  String get triviaAchievementUnlocked;

  /// No description provided for @triviaAchievementLocked.
  ///
  /// In es, this message translates to:
  /// **'Bloqueado'**
  String get triviaAchievementLocked;

  /// No description provided for @triviaUnlocked.
  ///
  /// In es, this message translates to:
  /// **'¡Logro desbloqueado: {name}!'**
  String triviaUnlocked(String name);

  /// No description provided for @triviaLanguage.
  ///
  /// In es, this message translates to:
  /// **'Idioma'**
  String get triviaLanguage;

  /// No description provided for @achievementFirstGame.
  ///
  /// In es, this message translates to:
  /// **'Primera partida'**
  String get achievementFirstGame;

  /// No description provided for @achievementFirstGameDesc.
  ///
  /// In es, this message translates to:
  /// **'Juega una partida.'**
  String get achievementFirstGameDesc;

  /// No description provided for @achievementSharpEye.
  ///
  /// In es, this message translates to:
  /// **'Buen ojo'**
  String get achievementSharpEye;

  /// No description provided for @achievementSharpEyeDesc.
  ///
  /// In es, this message translates to:
  /// **'Consigue 1 500 puntos en una partida.'**
  String get achievementSharpEyeDesc;

  /// No description provided for @achievementPerfect.
  ///
  /// In es, this message translates to:
  /// **'Pokédex viviente'**
  String get achievementPerfect;

  /// No description provided for @achievementPerfectDesc.
  ///
  /// In es, this message translates to:
  /// **'Acierta las 10 preguntas de una partida.'**
  String get achievementPerfectDesc;

  /// No description provided for @achievementRegular.
  ///
  /// In es, this message translates to:
  /// **'Constancia'**
  String get achievementRegular;

  /// No description provided for @achievementRegularDesc.
  ///
  /// In es, this message translates to:
  /// **'Juega 10 partidas.'**
  String get achievementRegularDesc;

  /// No description provided for @achievementMaster.
  ///
  /// In es, this message translates to:
  /// **'Maestro Pokémon'**
  String get achievementMaster;

  /// No description provided for @achievementMasterDesc.
  ///
  /// In es, this message translates to:
  /// **'Acumula 100 aciertos.'**
  String get achievementMasterDesc;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'es'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
