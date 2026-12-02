import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/ui/app_theme.dart';
import '../../../../core/ui/empty_state_view.dart';
import '../../../../core/ui/entrance.dart';
import '../../../../core/ui/insets.dart';
import '../../../../core/ui/window_size.dart';
import '../../../favorites/presentation/widgets/favorite_button.dart';
import '../../domain/pokemon_detail.dart';
import '../format/failure_message.dart';
import '../format/pokemon_format.dart';
import '../format/type_colors.dart';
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

    // El detalle toma el color del tipo principal. Se reconstruye el tema
    // entero desde esa semilla, así todos los pares de colores (fondo y
    // texto) siguen teniendo contraste. Solo cambia este subárbol: el
    // indicador y la navegación conservan el tema de la app.
    final seed = typeColors[detail?.types.firstOrNull];
    final base = Theme.of(context);
    // El tema que da Theme.of ya trae la tipografía del idioma aplicada. Al
    // del tipo hay que aplicársela igual: el fundido entre dos temas con
    // estilos de texto de distinta forma falla.
    final themed = seed == null
        ? base
        : ThemeData.localize(
            buildTheme(base.brightness, seed: seed),
            base.typography.geometryThemeFor(
              MaterialLocalizations.of(context).scriptCategory,
            ),
          );

    return AnimatedTheme(
      data: themed,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            // El nombre va grande en la cabecera; la barra lleva el número.
            formatDexNumber(detail?.speciesId ?? widget.pokemonId),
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
      ),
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
    final header = DetailHeader(pokemonId: pokemonId, detail: d);

    if (d == null) {
      return ListView(
        children: [
          header,
          const Padding(
            padding: EdgeInsets.all(Insets.l),
            child: Center(child: CircularProgressIndicator()),
          ),
        ],
      );
    }

    // Las secciones se construyen una vez y se colocan según el ancho.
    final left = [
      DetailSection(
        title: 'Estadísticas',
        child: StatsSection(stats: d.stats, total: d.statTotal),
      ),
      DetailSection(
        title: 'Habilidades',
        child: AbilitiesSection(abilities: d.abilities),
      ),
    ];
    final right = [
      DetailSection(
        title: 'Evoluciones',
        child: EvolutionSection(
          steps: d.evolution,
          currentSpeciesId: d.speciesId,
        ),
      ),
      DetailSection(
        title: 'Debilidades y resistencias',
        child: MatchupsSection(matchups: d.matchups),
      ),
      DetailSection(
        title: 'Datos',
        child: MetadataSection(detail: d),
      ),
    ];
    final wide = WindowSize.of(context) == WindowSize.expanded;

    // Una sola lista: las secciones fijas van como cajas y los movimientos
    // aportan su propia lista virtualizada, a todo el ancho.
    return CustomScrollView(
      slivers: [
        if (wide)
          SliverToBoxAdapter(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [header, ...left],
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: right,
                  ),
                ),
              ],
            ),
          )
        else
          for (final (i, section) in [header, ...left, ...right].indexed)
            SliverToBoxAdapter(
              // La cabecera no entra animada: es el destino de la imagen
              // que viene volando desde el catálogo.
              child: i == 0 ? section : entrance(context, section, index: i),
            ),
        MovesSection(pokemonId: d.id),
        SliverToBoxAdapter(child: _UpdatedAt(d.lastSyncedAt)),
      ],
    );
  }
}

class _UpdatedAt extends StatelessWidget {
  const _UpdatedAt(this.at);

  final DateTime? at;

  @override
  Widget build(BuildContext context) {
    final at = this.at;
    if (at == null) return const SizedBox(height: Insets.l);

    final local = at.toLocal();
    final time = TimeOfDay.fromDateTime(local).format(context);
    return Padding(
      padding: const EdgeInsets.all(Insets.m),
      child: Text(
        'Datos guardados en el teléfono · actualizados el '
        '${local.day}/${local.month} a las $time',
        style: Theme.of(context).textTheme.bodySmall,
      ),
    );
  }
}
