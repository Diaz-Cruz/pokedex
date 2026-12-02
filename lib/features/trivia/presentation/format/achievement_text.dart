import '../../../../l10n/app_localizations.dart';
import '../../domain/trivia.dart';

String achievementName(AppLocalizations t, Achievement a) => switch (a) {
  Achievement.firstGame => t.achievementFirstGame,
  Achievement.sharpEye => t.achievementSharpEye,
  Achievement.perfect => t.achievementPerfect,
  Achievement.regular => t.achievementRegular,
  Achievement.master => t.achievementMaster,
};

String achievementDescription(AppLocalizations t, Achievement a) => switch (a) {
  Achievement.firstGame => t.achievementFirstGameDesc,
  Achievement.sharpEye => t.achievementSharpEyeDesc,
  Achievement.perfect => t.achievementPerfectDesc,
  Achievement.regular => t.achievementRegularDesc,
  Achievement.master => t.achievementMasterDesc,
};
