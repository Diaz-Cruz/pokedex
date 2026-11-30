import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
        CatalogEmpty() => _MessageView(
          icon: Icons.inbox_outlined,
          message: 'PokeAPI no devolvió ningún Pokémon.',
          onRetry: retry,
        ),
        CatalogError(:final failure) => _MessageView(
          icon: Icons.cloud_off_outlined,
          message: failureMessage(failure),
          onRetry: retry,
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
            itemBuilder: (context, index) => PokemonTile(pokemon: items[index]),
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

class _MessageView extends StatelessWidget {
  const _MessageView({
    required this.icon,
    required this.message,
    required this.onRetry,
  });

  final IconData icon;
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48),
            const SizedBox(height: 16),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Reintentar'),
            ),
          ],
        ),
      ),
    );
  }
}
