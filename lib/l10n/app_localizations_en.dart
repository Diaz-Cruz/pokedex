// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get triviaTitle => 'Trivia';

  @override
  String get triviaWhoIsThis => 'Who\'s that Pokémon?';

  @override
  String triviaRules(int questions, int seconds) {
    return '$questions silhouettes, $seconds seconds each. Every correct answer is worth 100 points, plus 10 for each second left.';
  }

  @override
  String get triviaStart => 'Play';

  @override
  String get triviaPreparing => 'Getting the game ready…';

  @override
  String triviaNotEnough(int needed, int count) {
    return 'To play offline you need at least $needed Pokémon with a saved image, and you have $count. When you are online, open some Pokémon or tap Play to download them.';
  }

  @override
  String triviaQuestionOf(int current, int total) {
    return 'Question $current of $total';
  }

  @override
  String triviaSecondsLeft(int seconds) {
    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: '$seconds seconds left',
      one: '1 second left',
    );
    return '$_temp0';
  }

  @override
  String triviaScore(int score) {
    return 'Score: $score';
  }

  @override
  String get triviaCorrect => 'Correct!';

  @override
  String triviaWrong(String name) {
    return 'No. It was $name';
  }

  @override
  String triviaTimeUp(String name) {
    return 'Time\'s up. It was $name';
  }

  @override
  String get triviaSilhouette => 'Silhouette of a Pokémon';

  @override
  String get triviaQuit => 'Quit the game';

  @override
  String triviaResultSummary(int correct, int total, int score) {
    return '$correct of $total correct · $score points';
  }

  @override
  String get triviaNotSaved => 'This game could not be saved.';

  @override
  String get triviaPlayAgain => 'Play again';

  @override
  String get triviaRanking => 'Best games';

  @override
  String triviaRankingEntry(int score, int correct, int total) {
    return '$score points · $correct/$total';
  }

  @override
  String get triviaNoGames => 'You haven\'t played any games yet.';

  @override
  String get triviaAchievements => 'Achievements';

  @override
  String get triviaAchievementUnlocked => 'Unlocked';

  @override
  String get triviaAchievementLocked => 'Locked';

  @override
  String triviaUnlocked(String name) {
    return 'Achievement unlocked: $name!';
  }

  @override
  String get triviaLanguage => 'Language';

  @override
  String get achievementFirstGame => 'First game';

  @override
  String get achievementFirstGameDesc => 'Play one game.';

  @override
  String get achievementSharpEye => 'Sharp eye';

  @override
  String get achievementSharpEyeDesc => 'Score 1,500 points in a single game.';

  @override
  String get achievementPerfect => 'Living Pokédex';

  @override
  String get achievementPerfectDesc =>
      'Get all 10 questions right in one game.';

  @override
  String get achievementRegular => 'Regular';

  @override
  String get achievementRegularDesc => 'Play 10 games.';

  @override
  String get achievementMaster => 'Pokémon Master';

  @override
  String get achievementMasterDesc => 'Reach 100 correct answers.';
}
