import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/ui/empty_state_view.dart';
import '../../../favorites/presentation/widgets/favorite_button.dart';
import '../../domain/pokemon_detail.dart';
import '../format/failure_message.dart';
import '../format/pokemon_format.dart';
import '../providers/detail_providers.dart';
import '../widgets/detail/abilities_section.dart';
import '../widgets/detail/detail_header.dart';
import '../widgets/detail/detail_section.dart';
import '../widgets/detail/evolution_section.dart';
import '../widgets/detail/matchups_section.dart';
import '../widgets/detail/metadata_section.dart';
import '../widgets/detail/moves_section.dart';
import '../widgets/detail/stats_section.dart';
import '../widgets/share_card_button.dart';

class PokemonDetailScreen extends ConsumerStatefulWidget {
  const PokemonDetailScreen({super.key, required this.pokemonId});

  final int pokemonId;

  @override
  ConsumerState<PokemonDetailScreen> createState() =>
      _PokemonDetailScreenState();
}

class _PokemonDetailScreenState extends ConsumerState<PokemonDetailScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_refresh()));
  }

  Future<void> _refresh({bool force = false}) => ref
      .read(detailRefreshProvider(widget.pokemonId).notifier)
      .refresh(force: force);

  @override
  Widget build(BuildContext context) {
    final detail = ref.watch(pokemonDetailProvider(widget.pokemonId)).value;
    final failure = ref.watch(detailRefreshProvider(widget.pokemonId));

    return Scaffold(
      appBar: AppBar(
        title: Text(
          detail == null
              ? formatDexNumber(widget.pokemonId)
              : formatApiName(detail.name),
        ),
        actions: [
          if (detail != null) ...[
            FavoriteButton(pokemonId: detail.id),
            ShareCardButton(detail: detail),
          ],
        ],
      ),
      // Con datos locales nunca se muestra la pantalla de error.
      body: switch ((detail, failure)) {
        (null, final f?) => EmptyStateView(
          icon: Icons.cloud_off_outlined,
          message: detailFailureMessage(f),
          actionLabel: 'Reintentar',
          onAction: () => unawaited(_refresh(force: true)),
        ),
        _ => _DetailBody(pokemonId: widget.pokemonId, detail: detail),
      },
    );
  }
}

class _DetailBody extends StatelessWidget {
  const _DetailBody({required this.pokemonId, required this.detail});

  final int pokemonId;
  final PokemonDetail? detail;

  @override
  Widget build(BuildContext context) {
    final d = detail;
    // Una sola lista: las secciones fijas van como cajas y los movimientos
    // aportan su propia lista virtualizada.
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: DetailHeader(pokemonId: pokemonId, detail: d),
        ),
        if (d == null)
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            ),
          )
        else ...[
          _section(
            'Estadísticas',
            StatsSection(stats: d.stats, total: d.statTotal),
          ),
          _section('Habilidades', AbilitiesSection(abilities: d.abilities)),
          _section(
            'Evoluciones',
            EvolutionSection(steps: d.evolution, currentSpeciesId: d.speciesId),
          ),
          _section(
            'Debilidades y resistencias',
            MatchupsSection(matchups: d.matchups),
          ),
          _section('Datos', MetadataSection(detail: d)),
          MovesSection(pokemonId: d.id),
          SliverToBoxAdapter(child: _UpdatedAt(d.lastSyncedAt)),
        ],
      ],
    );
  }

  SliverToBoxAdapter _section(String title, Widget child) => SliverToBoxAdapter(
    child: DetailSection(title: title, child: child),
  );
}

class _UpdatedAt extends StatelessWidget {
  const _UpdatedAt(this.at);

  final DateTime? at;

  @override
  Widget build(BuildContext context) {
    final at = this.at;
    if (at == null) return const SizedBox(height: 24);

    final local = at.toLocal();
    final time = TimeOfDay.fromDateTime(local).format(context);
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Text(
        'Datos guardados en el teléfono · actualizados el '
        '${local.day}/${local.month} a las $time',
        style: Theme.of(context).textTheme.bodySmall,
      ),
    );
  }
}
