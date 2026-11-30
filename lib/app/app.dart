import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/connectivity/network_status.dart';
import '../core/connectivity/network_status_controller.dart';
import '../features/catalog/presentation/providers/catalog_providers.dart';
import '../features/catalog/presentation/screens/catalog_screen.dart';
import 'connectivity_banner/connectivity_banner.dart';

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
    ref.listen(networkStatusProvider, (previous, next) {
      if (previous == NetworkStatus.offline && next == NetworkStatus.online) {
        unawaited(ref.read(catalogRefreshProvider.notifier).refresh());
      }
    });

    const seed = Color(0xFFE3350D);
    const appBarTheme = AppBarTheme(
      backgroundColor: seed,
      foregroundColor: Colors.white,
      centerTitle: true,
      titleTextStyle: TextStyle(
        color: Colors.white,
        fontSize: 22,
        fontWeight: FontWeight.w800,
        letterSpacing: 1,
      ),
    );
    return MaterialApp(
      title: 'Pokédex',
      theme: ThemeData(colorSchemeSeed: seed, appBarTheme: appBarTheme),
      darkTheme: ThemeData(
        colorSchemeSeed: seed,
        brightness: Brightness.dark,
        appBarTheme: appBarTheme,
      ),
      builder: (context, child) => Column(
        children: [
          const ConnectivityBanner(),
          Expanded(
            child: MediaQuery.removePadding(
              context: context,
              removeTop: true,
              child: child!,
            ),
          ),
        ],
      ),
      home: const CatalogScreen(),
    );
  }
}
