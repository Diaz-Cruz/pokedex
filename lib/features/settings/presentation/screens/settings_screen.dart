import 'package:flutter/material.dart';

import '../../../../core/ui/empty_state_view.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Ajustes')),
    body: const EmptyStateView(
      icon: Icons.settings_outlined,
      message: 'Herramientas de prueba de la app.',
    ),
  );
}
