import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/ui/empty_state_view.dart';
import '../../../../core/ui/insets.dart';
import '../../../../core/ui/status_colors.dart';
import '../../../../core/ui/window_size.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../catalog/presentation/format/pokemon_format.dart';
import '../../../catalog/presentation/widgets/pokemon_image.dart';
import '../../domain/trivia.dart';
import '../format/achievement_text.dart';
import '../providers/trivia_controller.dart';
import '../providers/trivia_language.dart';
import '../providers/trivia_providers.dart';

class TriviaScreen extends ConsumerWidget {
  const TriviaScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Cambia el idioma solo de este subárbol; el resto de la app no se entera.
    return Localizations.override(
      context: context,
      locale: ref.watch(triviaLanguageProvider).value ?? const Locale('es'),
      child: const _TriviaScaffold(),
    );
  }
}

// Widget aparte para que su context quede dentro del Localizations.override.
class _TriviaScaffold extends ConsumerWidget {
  const _TriviaScaffold();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final state = ref.watch(triviaControllerProvider);
    final game = ref.read(triviaControllerProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: Text(t.triviaTitle),
        leading: state is TriviaPlaying
            ? IconButton(
                icon: const Icon(Icons.close),
                tooltip: t.triviaQuit,
                onPressed: game.reset,
              )
            : null,
        actions: const [_LanguageToggle(), SizedBox(width: 8)],
      ),
      // En pantallas anchas el juego queda centrado, no estirado.
      body: ReadableWidth(
        child: switch (state) {
          TriviaIdle() => _Lobby(onStart: game.start),
          TriviaPreparing() => Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircularProgressIndicator(),
                const SizedBox(height: 16),
                Text(t.triviaPreparing),
              ],
            ),
          ),
          TriviaNotEnough(:final available) => EmptyStateView(
            icon: Icons.image_not_supported_outlined,
            message: t.triviaNotEnough(
              TriviaRules.minPokemonWithImage,
              available,
            ),
            actionLabel: t.triviaStart,
            onAction: game.start,
          ),
          final TriviaPlaying playing => _QuestionView(
            state: playing,
            onAnswer: game.answer,
          ),
          TriviaFinished(:final result, :final unlocked, :final saved) =>
            _ResultView(
              result: result,
              unlocked: unlocked,
              saved: saved,
              onPlayAgain: game.start,
            ),
        },
      ),
    );
  }
}

class _LanguageToggle extends ConsumerWidget {
  const _LanguageToggle();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final current = Localizations.localeOf(context).languageCode;
    return Semantics(
      label: t.triviaLanguage,
      container: true,
      child: SegmentedButton<String>(
        showSelectedIcon: false,
        // La barra es roja en los dos temas: colores fijos que se leen
        // sobre ella.
        style: SegmentedButton.styleFrom(
          foregroundColor: Colors.white,
          selectedForegroundColor: Colors.black87,
          selectedBackgroundColor: Colors.white,
          side: const BorderSide(color: Colors.white),
          // Cada mitad mide al menos 48 de alto: es el mínimo para tocar.
          minimumSize: const Size(48, 48),
          tapTargetSize: MaterialTapTargetSize.padded,
        ),
        segments: const [
          ButtonSegment(value: 'es', label: Text('ES')),
          ButtonSegment(value: 'en', label: Text('EN')),
        ],
        selected: {current == 'en' ? 'en' : 'es'},
        onSelectionChanged: (selection) => ref
            .read(triviaLanguageProvider.notifier)
            .set(Locale(selection.single)),
      ),
    );
  }
}

class _Lobby extends StatelessWidget {
  const _Lobby({required this.onStart});

  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(Insets.m),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(Insets.l),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Icon(
                  Icons.quiz_outlined,
                  size: 56,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(height: Insets.m),
                Text(
                  t.triviaWhoIsThis,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineSmall,
                ),
                const SizedBox(height: Insets.s),
                Text(
                  t.triviaRules(
                    TriviaRules.questionsPerGame,
                    TriviaRules.secondsPerQuestion,
                  ),
                  textAlign: TextAlign.center,
                  style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
                ),
                const SizedBox(height: Insets.l),
                FilledButton.icon(
                  onPressed: onStart,
                  icon: const Icon(Icons.play_arrow),
                  label: Text(t.triviaStart),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: Insets.m),
        const _Panel(child: _Ranking()),
        const SizedBox(height: Insets.m),
        const _Panel(child: _Achievements()),
      ],
    );
  }
}

class _QuestionView extends StatelessWidget {
  const _QuestionView({required this.state, required this.onAnswer});

  final TriviaPlaying state;
  final void Function(String) onAnswer;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final q = state.current;
    final scheme = Theme.of(context).colorScheme;
    final answerName = formatApiName(q.answer.name);

    return ListView(
      padding: const EdgeInsets.all(Insets.m),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                t.triviaQuestionOf(state.index + 1, state.questions.length),
              ),
            ),
            Text(t.triviaScore(state.score)),
          ],
        ),
        const SizedBox(height: 8),
        // El tiempo va con barra y con texto: la barra se lee de un vistazo
        // y el texto no depende de la vista.
        ExcludeSemantics(
          child: LinearProgressIndicator(
            value: state.secondsLeft / TriviaRules.secondsPerQuestion,
            minHeight: 10,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(height: 4),
        Text(t.triviaSecondsLeft(state.secondsLeft)),
        const SizedBox(height: 16),
        Text(
          t.triviaWhoIsThis,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 8),
        Center(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 400),
            // La silueta es la misma imagen pintada de un solo color. Usa el
            // color del texto: negra no se vería en tema oscuro. Su etiqueta
            // accesible no dice el nombre hasta que se revela.
            child: state.revealed
                ? PokemonImage(
                    key: ValueKey('revealed-${q.answer.id}'),
                    url: q.answer.imageUrl,
                    size: 220,
                    semanticLabel: answerName,
                  )
                : ColorFiltered(
                    key: ValueKey('silhouette-${q.answer.id}'),
                    colorFilter: ColorFilter.mode(
                      scheme.onSurface,
                      BlendMode.srcIn,
                    ),
                    child: PokemonImage(
                      url: q.answer.imageUrl,
                      size: 220,
                      semanticLabel: t.triviaSilhouette,
                    ),
                  ),
          ),
        ),
        const SizedBox(height: 16),
        // En columna y a todo el ancho: con texto grande un nombre largo cabe.
        for (final option in q.options)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _OptionButton(
              label: formatApiName(option),
              isAnswer: option == q.answer.name,
              isChosen: option == state.chosen,
              revealed: state.revealed,
              onTap: () => onAnswer(option),
            ),
          ),
        if (state.revealed)
          Semantics(
            liveRegion: true,
            child: Text(
              state.timedOut
                  ? t.triviaTimeUp(answerName)
                  : state.chosen == q.answer.name
                  ? t.triviaCorrect
                  : t.triviaWrong(answerName),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
      ],
    );
  }
}

class _OptionButton extends StatelessWidget {
  const _OptionButton({
    required this.label,
    required this.isAnswer,
    required this.isChosen,
    required this.revealed,
    required this.onTap,
  });

  final String label;
  final bool isAnswer;
  final bool isChosen;
  final bool revealed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // Acierto y error se distinguen por el icono, no solo por el color.
    final (icon, tone) = !revealed
        ? (null, null)
        : isAnswer
        ? (Icons.check_circle, StatusColors.ok(scheme.brightness))
        : isChosen
        ? (Icons.cancel, scheme.error)
        : (null, null);

    return OutlinedButton(
      onPressed: revealed ? null : onTap,
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(56),
        backgroundColor: scheme.surfaceContainerLowest,
        foregroundColor: scheme.onSurface,
        // Al revelar los botones se desactivan, pero la respuesta tiene que
        // seguir leyéndose bien.
        disabledForegroundColor: tone ?? scheme.onSurfaceVariant,
        side: BorderSide(
          color: tone ?? scheme.outlineVariant,
          width: tone == null ? 1 : 2,
        ),
        textStyle: Theme.of(
          context,
        ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
      ),
      child: Row(
        children: [
          Expanded(child: Text(label)),
          if (icon != null) Icon(icon),
        ],
      ),
    );
  }
}

class _ResultView extends StatelessWidget {
  const _ResultView({
    required this.result,
    required this.unlocked,
    required this.saved,
    required this.onPlayAgain,
  });

  final TriviaGameResult result;
  final Set<Achievement> unlocked;
  final bool saved;
  final VoidCallback onPlayAgain;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(Insets.m),
      children: [
        Icon(Icons.flag_outlined, size: 56, color: theme.colorScheme.primary),
        const SizedBox(height: 12),
        Semantics(
          liveRegion: true,
          child: Text(
            t.triviaResultSummary(
              result.correctAnswers,
              result.totalQuestions,
              result.score,
            ),
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineSmall,
          ),
        ),
        if (!saved) ...[
          const SizedBox(height: 8),
          Text(
            t.triviaNotSaved,
            textAlign: TextAlign.center,
            style: TextStyle(color: theme.colorScheme.error),
          ),
        ],
        const SizedBox(height: 12),
        for (final a in unlocked)
          Card(
            child: ListTile(
              leading: Icon(
                Icons.emoji_events,
                color: StatusColors.warning(theme.brightness),
              ),
              title: Text(
                t.triviaUnlocked(achievementName(t, a)),
                style: theme.textTheme.titleSmall,
              ),
            ),
          ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: onPlayAgain,
          icon: const Icon(Icons.replay),
          label: Text(t.triviaPlayAgain),
        ),
        const SizedBox(height: 24),
        const _Panel(child: _Ranking()),
        const SizedBox(height: 16),
        const _Panel(child: _Achievements()),
      ],
    );
  }
}

class _Ranking extends ConsumerWidget {
  const _Ranking();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final games = ref.watch(triviaRankingProvider).value ?? const [];
    final dates = MaterialLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(t.triviaRanking, style: theme.textTheme.titleMedium),
        if (games.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(t.triviaNoGames),
          ),
        for (final (i, g) in games.indexed)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: CircleAvatar(child: Text('${i + 1}')),
            title: Text(
              t.triviaRankingEntry(g.score, g.correctAnswers, g.totalQuestions),
            ),
            subtitle: Text(dates.formatCompactDate(g.playedAt)),
          ),
      ],
    );
  }
}

class _Achievements extends ConsumerWidget {
  const _Achievements();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final stats = ref.watch(triviaStatsProvider).value ?? const TriviaStats();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          t.triviaAchievements,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        for (final a in Achievement.values)
          _AchievementTile(a, unlocked: a.unlockedBy(stats)),
      ],
    );
  }
}

class _AchievementTile extends StatelessWidget {
  const _AchievementTile(this.achievement, {required this.unlocked});

  final Achievement achievement;
  final bool unlocked;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    // Trofeo o candado: el estado no depende solo del gris.
    return Semantics(
      value: unlocked ? t.triviaAchievementUnlocked : t.triviaAchievementLocked,
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Icon(unlocked ? Icons.emoji_events : Icons.lock_outline),
        title: Text(achievementName(t, achievement)),
        subtitle: Text(achievementDescription(t, achievement)),
        enabled: unlocked,
      ),
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(
        Insets.m,
        Insets.m,
        Insets.m,
        Insets.s,
      ),
      child: child,
    ),
  );
}
