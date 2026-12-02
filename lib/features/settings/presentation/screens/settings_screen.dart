import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/debug/api_down_simulation.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/network/graphql_gateway.dart';
import '../../../../core/ui/insets.dart';
import '../../../../core/ui/window_size.dart';
import '../../../catalog/presentation/providers/catalog_providers.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  // Tras cambiar el interruptor se pregunta a la puerta de inmediato, para
  // que el indicador cambie ya y no en la siguiente petición.
  Future<void> _setApiDown(WidgetRef ref, bool down) async {
    ref.read(apiDownSimulationProvider.notifier).set(down);
    final healthy = await ref.read(graphqlGatewayProvider).checkHealth();
    // Al apagarlo se retoma lo que la caída dejó a medias.
    if (!down && healthy) {
      await ref.read(catalogRefreshProvider.notifier).refresh();
    }
  }

  Future<void> _verifyIntegrity(BuildContext context, WidgetRef ref) async {
    String message;
    try {
      final restored = await ref
          .read(pokemonRepositoryProvider)
          .verifyIntegrity();
      message = restored == 0
          ? 'Sin alteraciones: los datos coinciden con lo verificado.'
          : 'Datos alterados detectados. Restaurados desde PokeAPI: '
                '$restored.';
    } on Failure {
      message =
          'Hay datos alterados, pero no se pudieron restaurar ahora. Se '
          'volverá a intentar.';
    }
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final apiDown = ref.watch(apiDownSimulationProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Ajustes')),
      body: ReadableWidth(
        child: ListView(
          padding: const EdgeInsets.all(Insets.m),
          children: [
            Text('Herramientas de prueba', style: theme.textTheme.titleMedium),
            const SizedBox(height: Insets.xs),
            Text(
              'Para demostrar el comportamiento ante fallos y verificar la '
              'base de datos.',
              style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: Insets.m),
            Card(
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  SwitchListTile(
                    secondary: const Icon(Icons.cloud_off),
                    title: const Text('Simular API caída'),
                    subtitle: const Text(
                      'Con red activa, PokeAPI responde un error 503.',
                    ),
                    value: apiDown,
                    onChanged: (down) => _setApiDown(ref, down),
                  ),
                  const Divider(),
                  ListTile(
                    leading: const Icon(Icons.verified_outlined),
                    title: const Text('Comprobar integridad ahora'),
                    subtitle: const Text(
                      'Compara la base con lo último verificado de PokeAPI y '
                      'restaura lo alterado.',
                    ),
                    onTap: () => _verifyIntegrity(context, ref),
                  ),
                  const Divider(),
                  ListTile(
                    leading: const Icon(Icons.storage_outlined),
                    title: const Text('Inspector de base de datos'),
                    subtitle: const Text('Conteos por tabla y consola SQL.'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.go('/settings/inspector'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
