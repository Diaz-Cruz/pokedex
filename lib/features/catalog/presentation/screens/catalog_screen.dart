import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/ui/empty_state_view.dart';
import '../../../../core/ui/insets.dart';
import '../../../../core/ui/pokeball.dart';
import '../../../favorites/presentation/providers/favorites_providers.dart';
import '../../domain/catalog_query.dart';
import '../format/failure_message.dart';
import '../format/pokemon_format.dart';
import '../format/type_colors.dart';
import '../providers/catalog_providers.dart';
import '../providers/catalog_query_controller.dart';
import '../widgets/catalog_skeleton.dart';
import '../widgets/pokemon_grid.dart';
import '../widgets/type_icon.dart';

class CatalogScreen extends ConsumerStatefulWidget {
  const CatalogScreen({super.key});

  @override
  ConsumerState<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends ConsumerState<CatalogScreen> {
  final _search = TextEditingController();
  bool _searchRestored = false;

  @override
  void initState() {
    super.initState();
    // Cuando llega la consulta guardada, el campo muestra su texto una sola
    // vez. Después manda lo que escriba el usuario.
    ref.listenManual(catalogQueryProvider, (_, next) {
      final q = next.value;
      if (q != null && !_searchRestored) {
        _searchRestored = true;
        _search.text = q.search;
      }
    }, fireImmediately: true);
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  CatalogQueryController get _query => ref.read(catalogQueryProvider.notifier);

  void _clearAll() {
    _search.clear();
    _query.clear();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(catalogViewStateProvider);
    final query = ref.watch(catalogQueryProvider).value;
    final favorites = ref.watch(favoriteIdsProvider).value ?? const <int>{};
    final scheme = Theme.of(context).colorScheme;
    Future<void> retry() =>
        ref.read(catalogRefreshProvider.notifier).refresh(force: true);

    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Pokeball(size: 26, color: Colors.white),
            SizedBox(width: 10),
            Text('Pokédex'),
          ],
        ),
      ),
      body: Column(
        children: [
          // Búsqueda y filtros en una banda propia, separada de la lista.
          Material(
            color: scheme.surfaceContainerLowest,
            shape: Border(bottom: BorderSide(color: scheme.outlineVariant)),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    Insets.m,
                    Insets.s,
                    Insets.m,
                    0,
                  ),
                  // Campo con forma de píldora. No es el SearchBar de Material: su
                  // zona táctil para el lector de pantalla mide 24 dp de alto y no
                  // llega a los 48 que se exigen.
                  child: TextField(
                    controller: _search,
                    // Desactivado mientras carga la consulta guardada, para no
                    // escribir sobre ella antes de restaurarla.
                    enabled: query != null,
                    textInputAction: TextInputAction.search,
                    onChanged: _query.onSearchChanged,
                    decoration: InputDecoration(
                      hintText: 'Buscar por nombre',
                      prefixIcon: const Icon(Icons.search),
                      // Escucha al campo: el botón aparece al escribir sin
                      // reconstruir la pantalla entera.
                      suffixIcon: ValueListenableBuilder(
                        valueListenable: _search,
                        builder: (context, value, _) => value.text.isEmpty
                            ? const SizedBox.shrink()
                            : IconButton(
                                tooltip: 'Borrar búsqueda',
                                icon: const Icon(Icons.close),
                                onPressed: () {
                                  _search.clear();
                                  _query.onSearchChanged('');
                                },
                              ),
                      ),
                      filled: true,
                      fillColor: scheme.surfaceContainer,
                      border: const OutlineInputBorder(
                        borderRadius: BorderRadius.all(Radius.circular(28)),
                        borderSide: BorderSide.none,
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: const BorderRadius.all(
                          Radius.circular(28),
                        ),
                        borderSide: BorderSide(color: scheme.primary, width: 2),
                      ),
                    ),
                  ),
                ),
                if (query != null)
                  _FilterBar(query: query, onClear: _clearAll)
                else
                  const SizedBox(height: Insets.s),
              ],
            ),
          ),
          Expanded(
            child: switch (state) {
              CatalogLoading() => const CatalogSkeleton(),
              CatalogNoResults() => EmptyStateView(
                icon: Icons.search_off,
                message:
                    'Ningún Pokémon guardado coincide con la búsqueda o los '
                    'filtros.',
                actionLabel: 'Limpiar filtros',
                onAction: _clearAll,
              ),
              CatalogEmpty() => EmptyStateView(
                icon: Icons.inbox_outlined,
                message: 'PokeAPI no devolvió ningún Pokémon.',
                actionLabel: 'Reintentar',
                onAction: retry,
              ),
              CatalogError(:final failure) => EmptyStateView(
                icon: Icons.cloud_off_outlined,
                message: failureMessage(failure),
                actionLabel: 'Reintentar',
                onAction: retry,
              ),
              CatalogData(:final items, :final partial) => RefreshIndicator(
                onRefresh: retry,
                child: CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  // Al desplazar los resultados el teclado se esconde.
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  slivers: [
                    if (partial != null)
                      SliverToBoxAdapter(child: _PartialNotice(partial)),
                    SliverToBoxAdapter(child: _Count(items.length)),
                    PokemonSliverGrid(
                      items: items,
                      favoriteIds: favorites,
                      onTap: (pokemon) =>
                          context.go('/catalog/pokemon/${pokemon.id}'),
                    ),
                  ],
                ),
              ),
            },
          ),
        ],
      ),
    );
  }
}

class _FilterBar extends ConsumerWidget {
  const _FilterBar({required this.query, required this.onClear});

  final CatalogQuery query;
  final VoidCallback onClear;

  static const _sortLabels = {
    CatalogSort.number: 'Número',
    CatalogSort.name: 'Nombre',
    CatalogSort.statTotal: 'Total de estadísticas',
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(catalogQueryProvider.notifier);
    final types = ref.watch(catalogTypesProvider).value ?? const <String>[];
    final generations =
        ref.watch(catalogGenerationsProvider).value ?? const <int>[];
    final type = query.type;
    final generation = query.generation;

    // Fila desplazable: con texto grande o pantalla estrecha se desliza en
    // lugar de desbordar. El chip activo dice su valor, no solo cambia de
    // color.
    return Align(
      alignment: Alignment.centerLeft,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(
          horizontal: Insets.m,
          vertical: Insets.s,
        ),
        child: Row(
          children: [
            FilterChip(
              label: Text(type == null ? 'Tipo' : formatApiName(type)),
              selected: type != null,
              onSelected: (_) => _choose<String?>(
                context,
                'Tipo',
                [(null, 'Todos'), for (final t in types) (t, formatApiName(t))],
                type,
                notifier.setType,
                // Cada tipo con su icono, además del nombre.
                avatar: (t) => t == null
                    ? null
                    : TypeIcon(
                        t,
                        size: 18,
                        color: typeColors[t] ?? Colors.grey,
                      ),
              ),
            ),
            const SizedBox(width: Insets.s),
            FilterChip(
              label: Text(
                generation == null ? 'Generación' : 'Generación $generation',
              ),
              selected: generation != null,
              onSelected: (_) => _choose<int?>(
                context,
                'Generación',
                [
                  (null, 'Todas'),
                  for (final g in generations) (g, 'Generación $g'),
                ],
                generation,
                notifier.setGeneration,
              ),
            ),
            const SizedBox(width: Insets.s),
            ActionChip(
              avatar: const Icon(Icons.sort, size: 18),
              label: Text(_sortLabels[query.sort]!),
              onPressed: () => _choose<CatalogSort>(
                context,
                'Ordenar por',
                [for (final e in _sortLabels.entries) (e.key, e.value)],
                query.sort,
                notifier.setSort,
              ),
            ),
            if (query.isFiltered) ...[
              const SizedBox(width: Insets.s),
              TextButton(onPressed: onClear, child: const Text('Limpiar')),
            ],
          ],
        ),
      ),
    );
  }
}

// Hoja inferior con opciones de las que se elige una. Sirve para tipos,
// generaciones y orden.
Future<void> _choose<T>(
  BuildContext context,
  String title,
  List<(T, String)> options,
  T selected,
  void Function(T) onSelected, {
  Widget? Function(T value)? avatar,
}) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    builder: (sheet) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(Insets.m),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(sheet).textTheme.titleMedium),
            const SizedBox(height: Insets.m),
            Wrap(
              spacing: Insets.s,
              runSpacing: Insets.s,
              children: [
                for (final (value, label) in options)
                  ChoiceChip(
                    avatar: avatar?.call(value),
                    label: Text(label),
                    selected: value == selected,
                    onSelected: (_) {
                      onSelected(value);
                      Navigator.pop(sheet);
                    },
                  ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

class _PartialNotice extends StatelessWidget {
  const _PartialNotice(this.partial);

  final ({int local, int? remote}) partial;

  @override
  Widget build(BuildContext context) {
    final total = partial.remote == null ? '' : ' de ${partial.remote}';
    return Card(
      margin: const EdgeInsets.fromLTRB(Insets.m, Insets.s, Insets.m, 0),
      child: ListTile(
        leading: const Icon(Icons.info_outline),
        title: Text(
          'Catálogo incompleto: ${partial.local}$total Pokémon guardados.',
        ),
        subtitle: const Text(
          'La búsqueda y los filtros usan solo lo descargado.',
        ),
      ),
    );
  }
}

class _Count extends StatelessWidget {
  const _Count(this.count);

  final int count;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(Insets.m, Insets.m, Insets.m, 0),
      child: Text(
        '$count Pokémon',
        style: theme.textTheme.labelLarge?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}
