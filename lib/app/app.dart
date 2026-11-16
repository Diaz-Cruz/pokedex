import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/catalog/presentation/providers/catalog_providers.dart';

class PokedexApp extends ConsumerStatefulWidget {
  const PokedexApp({super.key});

  @override
  ConsumerState<PokedexApp> createState() => _PokedexAppState();
}

class _PokedexAppState extends ConsumerState<PokedexApp> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => unawaited(_startSync()),
    );
  }

  Future<void> _startSync() async {
    await ref.read(pokemonRepositoryProvider).recoverInterruptedSync();
    await ref.read(catalogRefreshProvider.notifier).refresh();
  }

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(title: 'Pokédex', home: _ProvisionalHome());
  }
}

class _ProvisionalHome extends ConsumerWidget {
  const _ProvisionalHome();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(catalogViewStateProvider);
    final text = switch (state) {
      CatalogLoading() => 'Cargando…',
      CatalogEmpty() => 'Vacío',
      CatalogError(:final failure) => 'Error: ${failure.runtimeType}',
      CatalogData(:final items, :final isSyncing) =>
        '${items.length} Pokémon${isSyncing ? ' (sincronizando)' : ''}',
    };
    return Scaffold(body: Center(child: Text(text)));
  }
}
