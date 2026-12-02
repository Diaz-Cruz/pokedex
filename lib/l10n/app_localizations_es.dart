// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get triviaTitle => 'Trivia';

  @override
  String get triviaWhoIsThis => '¿Quién es este Pokémon?';

  @override
  String triviaRules(int questions, int seconds) {
    return '$questions siluetas, $seconds segundos para cada una. Cada acierto vale 100 puntos, más 10 por cada segundo que sobre.';
  }

  @override
  String get triviaStart => 'Jugar';

  @override
  String get triviaPreparing => 'Preparando la partida…';

  @override
  String triviaNotEnough(int needed, int count) {
    return 'Para jugar sin conexión necesitas al menos $needed Pokémon con imagen guardada, y tienes $count. Con conexión, abre algunos Pokémon o pulsa Jugar para descargarlas.';
  }

  @override
  String triviaQuestionOf(int current, int total) {
    return 'Pregunta $current de $total';
  }

  @override
  String triviaSecondsLeft(int seconds) {
    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: 'Quedan $seconds segundos',
      one: 'Queda 1 segundo',
    );
    return '$_temp0';
  }

  @override
  String triviaScore(int score) {
    return 'Puntos: $score';
  }

  @override
  String get triviaCorrect => '¡Correcto!';

  @override
  String triviaWrong(String name) {
    return 'No. Era $name';
  }

  @override
  String triviaTimeUp(String name) {
    return 'Se acabó el tiempo. Era $name';
  }

  @override
  String get triviaSilhouette => 'Silueta de un Pokémon';

  @override
  String get triviaQuit => 'Abandonar la partida';

  @override
  String triviaResultSummary(int correct, int total, int score) {
    return '$correct de $total aciertos · $score puntos';
  }

  @override
  String get triviaNotSaved => 'No se pudo guardar esta partida.';

  @override
  String get triviaPlayAgain => 'Jugar otra vez';

  @override
  String get triviaRanking => 'Mejores partidas';

  @override
  String triviaRankingEntry(int score, int correct, int total) {
    return '$score puntos · $correct/$total';
  }

  @override
  String get triviaNoGames => 'Todavía no has jugado ninguna partida.';

  @override
  String get triviaAchievements => 'Logros';

  @override
  String get triviaAchievementUnlocked => 'Desbloqueado';

  @override
  String get triviaAchievementLocked => 'Bloqueado';

  @override
  String triviaUnlocked(String name) {
    return '¡Logro desbloqueado: $name!';
  }

  @override
  String get triviaLanguage => 'Idioma';

  @override
  String get achievementFirstGame => 'Primera partida';

  @override
  String get achievementFirstGameDesc => 'Juega una partida.';

  @override
  String get achievementSharpEye => 'Buen ojo';

  @override
  String get achievementSharpEyeDesc => 'Consigue 1 500 puntos en una partida.';

  @override
  String get achievementPerfect => 'Pokédex viviente';

  @override
  String get achievementPerfectDesc =>
      'Acierta las 10 preguntas de una partida.';

  @override
  String get achievementRegular => 'Constancia';

  @override
  String get achievementRegularDesc => 'Juega 10 partidas.';

  @override
  String get achievementMaster => 'Maestro Pokémon';

  @override
  String get achievementMasterDesc => 'Acumula 100 aciertos.';
}
