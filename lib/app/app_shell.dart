import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/ui/window_size.dart';

// Una sola lista de destinos para la barra y el riel: no pueden
// desincronizarse. Mismo orden que las ramas del router.
const _destinations = [
  (icon: Icons.list_alt_outlined, selected: Icons.list_alt, label: 'Catálogo'),
  (icon: Icons.favorite_outline, selected: Icons.favorite, label: 'Favoritos'),
  (icon: Icons.quiz_outlined, selected: Icons.quiz, label: 'Trivia'),
  (icon: Icons.settings_outlined, selected: Icons.settings, label: 'Ajustes'),
];

class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  void _go(int index) => navigationShell.goBranch(
    index,
    // Tocar la pestaña activa vuelve a su pantalla inicial.
    initialLocation: index == navigationShell.currentIndex,
  );

  @override
  Widget build(BuildContext context) {
    final size = WindowSize.of(context);

    if (size == WindowSize.compact) {
      return Scaffold(
        body: navigationShell,
        bottomNavigationBar: NavigationBar(
          selectedIndex: navigationShell.currentIndex,
          onDestinationSelected: _go,
          destinations: [
            for (final d in _destinations)
              NavigationDestination(
                icon: Icon(d.icon),
                selectedIcon: Icon(d.selected),
                label: d.label,
              ),
          ],
        ),
      );
    }

    // Con ancho de sobra, la navegación pasa a un riel lateral: la barra
    // inferior quitaría alto justo donde menos hay (teléfono en horizontal).
    final expanded = size == WindowSize.expanded;
    return Scaffold(
      body: SafeArea(
        top: false,
        bottom: false,
        right: false,
        child: Row(
          children: [
            // El riel no se desplaza solo. En horizontal y con texto grande
            // puede no caber, así que se le da scroll.
            LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: IntrinsicHeight(
                    child: NavigationRail(
                      selectedIndex: navigationShell.currentIndex,
                      onDestinationSelected: _go,
                      extended: expanded,
                      labelType: expanded
                          ? NavigationRailLabelType.none
                          : NavigationRailLabelType.all,
                      destinations: [
                        for (final d in _destinations)
                          NavigationRailDestination(
                            icon: Icon(d.icon),
                            selectedIcon: Icon(d.selected),
                            label: Text(d.label),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const VerticalDivider(width: 1),
            Expanded(child: navigationShell),
          ],
        ),
      ),
    );
  }
}
