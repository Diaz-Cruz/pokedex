import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../domain/pokemon_detail.dart';
import '../../format/detail_format.dart';
import '../../format/pokemon_format.dart';
import '../../providers/detail_providers.dart';
import 'detail_section.dart';

class MovesSection extends ConsumerStatefulWidget {
  const MovesSection({super.key, required this.pokemonId});

  final int pokemonId;

  @override
  ConsumerState<MovesSection> createState() => _MovesSectionState();
}

class _MovesSectionState extends ConsumerState<MovesSection> {
  // Los filtros elegidos son estado efímero; su resultado viene de la base.
  String? _versionGroup;
  String _method = 'level-up';
  bool _orderByLevel = true;

  // Sin elección del usuario: la versión más reciente que tenga movimientos
  // por nivel. La última de todas puede no tenerlos (solo MT, por ejemplo) y
  // la sección abriría vacía.
  String? _defaultVersionGroup(List<String> groups) {
    for (final g in groups) {
      final moves = ref
          .watch(
            movesProvider((
              pokemonId: widget.pokemonId,
              versionGroup: g,
              method: 'level-up',
              orderByLevel: true,
            )),
          )
          .value;
      if (moves == null) return null;
      if (moves.isNotEmpty) return g;
    }
    return groups.isEmpty ? null : groups.first;
  }

  @override
  Widget build(BuildContext context) {
    final groups =
        ref.watch(versionGroupsProvider(widget.pokemonId)).value ?? const [];
    final versionGroup = groups.contains(_versionGroup)
        ? _versionGroup
        : _defaultVersionGroup(groups);
    final byLevel = _orderByLevel && _method == 'level-up';

    final moves = versionGroup == null
        ? const <PokemonMove>[]
        : ref
                  .watch(
                    movesProvider((
                      pokemonId: widget.pokemonId,
                      versionGroup: versionGroup,
                      method: _method,
                      orderByLevel: byLevel,
                    )),
                  )
                  .value ??
              const <PokemonMove>[];

    return SliverMainAxisGroup(
      slivers: [
        SliverToBoxAdapter(
          child: DetailSection(
            title: 'Movimientos',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (versionGroup != null)
                  DropdownMenu<String>(
                    initialSelection: versionGroup,
                    expandedInsets: EdgeInsets.zero,
                    label: const Text('Versión del juego'),
                    dropdownMenuEntries: [
                      for (final g in groups)
                        DropdownMenuEntry(value: g, label: formatApiName(g)),
                    ],
                    onSelected: (g) => setState(() => _versionGroup = g),
                  ),
                const SizedBox(height: 12),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: SegmentedButton<String>(
                    segments: [
                      for (final e in moveMethods.entries)
                        ButtonSegment(value: e.key, label: Text(e.value)),
                    ],
                    selected: {_method},
                    onSelectionChanged: (s) =>
                        setState(() => _method = s.first),
                  ),
                ),
                if (_method == 'level-up') ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      const Text('Ordenar por'),
                      ChoiceChip(
                        label: const Text('Nivel'),
                        selected: _orderByLevel,
                        onSelected: (_) => setState(() => _orderByLevel = true),
                      ),
                      ChoiceChip(
                        label: const Text('Nombre'),
                        selected: !_orderByLevel,
                        onSelected: (_) =>
                            setState(() => _orderByLevel = false),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
        if (moves.isEmpty)
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'No aprende movimientos por este método en esta versión.',
              ),
            ),
          )
        else
          // Solo se construyen las filas visibles.
          SliverList.builder(
            itemCount: moves.length,
            itemBuilder: (context, index) {
              final m = moves[index];
              return ListTile(
                dense: true,
                leading: _method == 'level-up' ? Text('Nv. ${m.level}') : null,
                title: Text(formatApiName(m.name)),
              );
            },
          ),
      ],
    );
  }
}
