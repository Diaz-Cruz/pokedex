import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/catalog/presentation/providers/catalog_providers.dart';
import '../features/catalog/presentation/screens/catalog_screen.dart';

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
    const seed = Color(0xFFE3350D);
    return MaterialApp(
      title: 'Pokédex',
      theme: ThemeData(colorSchemeSeed: seed),
      darkTheme: ThemeData(colorSchemeSeed: seed, brightness: Brightness.dark),
      home: const CatalogScreen(),
    );
  }
}
