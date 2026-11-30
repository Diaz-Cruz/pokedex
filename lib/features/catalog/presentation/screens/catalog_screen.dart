import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/ui/empty_state_view.dart';
import '../format/failure_message.dart';
import '../providers/catalog_providers.dart';
import '../widgets/pokemon_tile.dart';

class CatalogScreen extends ConsumerWidget {
  const CatalogScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(catalogViewStateProvider);
    Future<void> retry() =>
        ref.read(catalogRefreshProvider.notifier).refresh(force: true);

    return Scaffold(
      appBar: AppBar(title: const Text('Pokédex')),
      body: switch (state) {
        CatalogLoading() => const _LoadingView(),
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
        CatalogData(:final items) => RefreshIndicator(
          onRefresh: retry,
          child: GridView.builder(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(12),
            gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 220,
              mainAxisExtent: MediaQuery.textScalerOf(context).scale(124),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
            ),
            itemCount: items.length,
            itemBuilder: (context, index) {
              final pokemon = items[index];
              return PokemonTile(
                pokemon: pokemon,
                onTap: () => context.go('/catalog/pokemon/${pokemon.id}'),
              );
            },
          ),
        ),
      },
    );
  }
}

class _LoadingView extends StatelessWidget {
  const _LoadingView();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 16),
          Text('Descargando el catálogo…'),
        ],
      ),
    );
  }
}
