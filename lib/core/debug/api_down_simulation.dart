import 'package:flutter_riverpod/flutter_riverpod.dart';

// Interruptor de Ajustes: con él activo, la puerta a GraphQL responde un 503
// sin salir a la red.
class ApiDownSimulation extends Notifier<bool> {
  @override
  bool build() => false;

  void set(bool down) => state = down;
}

final apiDownSimulationProvider = NotifierProvider<ApiDownSimulation, bool>(
  ApiDownSimulation.new,
);
