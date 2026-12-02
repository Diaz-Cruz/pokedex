import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/catalog/presentation/screens/catalog_screen.dart';
import '../features/catalog/presentation/screens/pokemon_detail_screen.dart';
import '../features/favorites/presentation/screens/favorites_screen.dart';
import '../features/settings/presentation/screens/inspector_screen.dart';
import '../features/settings/presentation/screens/settings_screen.dart';
import '../features/trivia/presentation/screens/trivia_screen.dart';
import 'app_shell.dart';

// El detalle cuelga de catálogo y de favoritos.
GoRoute _detailRoute() => GoRoute(
  path: 'pokemon/:id',
  builder: (context, state) {
    final id = int.tryParse(state.pathParameters['id'] ?? '');
    return id == null
        ? const _NotFoundScreen()
        // La key hace que cambiar de id (selector de formas) cree un State
        // nuevo: así se vuelve a pedir el detalle y se reinician los filtros.
        : PokemonDetailScreen(key: ValueKey(id), pokemonId: id);
  },
);

final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: '/catalog',
    errorBuilder: (context, state) => const _NotFoundScreen(),
    routes: [
      // Mismo orden que los destinos de la barra en AppShell.
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            AppShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            // Cada rama tiene su propio navegador, y la animación Hero
            // necesita un controlador en cada uno.
            observers: [HeroController()],
            routes: [
              GoRoute(
                path: '/catalog',
                builder: (context, state) => const CatalogScreen(),
                routes: [_detailRoute()],
              ),
            ],
          ),
          StatefulShellBranch(
            observers: [HeroController()],
            routes: [
              GoRoute(
                path: '/favorites',
                builder: (context, state) => const FavoritesScreen(),
                routes: [_detailRoute()],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/trivia',
                builder: (context, state) => const TriviaScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/settings',
                builder: (context, state) => const SettingsScreen(),
                routes: [
                  GoRoute(
                    path: 'inspector',
                    builder: (context, state) => const InspectorScreen(),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});

class _NotFoundScreen extends StatelessWidget {
  const _NotFoundScreen();

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(),
    body: const Center(child: Text('Esta pantalla no existe.')),
  );
}
