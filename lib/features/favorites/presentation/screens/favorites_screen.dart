import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/ui/empty_state_view.dart';

class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Favoritos')),
    body: EmptyStateView(
      icon: Icons.favorite_outline,
      message:
          'Aún no tienes favoritos. Ábrelos desde el detalle de un Pokémon.',
      actionLabel: 'Ir al catálogo',
      onAction: () => context.go('/catalog'),
    ),
  );
}
