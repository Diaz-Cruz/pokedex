import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:graphql/client.dart';

import '../debug/api_down_simulation.dart';
import 'api_health.dart';
import 'graphql_client_provider.dart';
import 'graphql_runner.dart';
import 'remote_exception.dart';

// Único punto por el que la app sale a PokeAPI. Cada petición informa si la
// API respondió bien o mal, y aquí se simula la caída.
class GraphQLGateway {
  GraphQLGateway(this._client, {required this.isApiDown, required this.health});

  final GraphQLClient _client;
  final bool Function() isApiDown;
  final ApiHealthController health;

  Future<Map<String, dynamic>> run({
    required String operation,
    required String document,
    Map<String, dynamic> variables = const {},
  }) async {
    try {
      if (isApiDown()) {
        debugPrint('[simulador] $operation: API caída simulada (503)');
        // Un 503 y no un corte de red: lo que se demuestra es la API
        // caída con la red activa. Una caída real no falla al instante.
        await Future<void>.delayed(const Duration(milliseconds: 300));
        throw const ServerErrorException(503);
      }
      final data = await runQuery(
        _client,
        operation: operation,
        document: document,
        variables: variables,
      );
      health.reportSuccess();
      return data;
    } on RemoteException catch (e) {
      health.reportFailure(e);
      rethrow;
    }
  }

  // La consulta más barata posible: __typename no lee ninguna tabla. Aun así
  // cuenta para el límite, por eso solo se usa en momentos puntuales.
  Future<bool> checkHealth() async {
    try {
      await run(operation: 'Health', document: 'query Health { __typename }');
      return true;
    } on RemoteException {
      return false;
    }
  }
}

final graphqlGatewayProvider = Provider<GraphQLGateway>(
  (ref) => GraphQLGateway(
    ref.watch(graphqlClientProvider),
    isApiDown: () => ref.read(apiDownSimulationProvider),
    health: ref.read(apiHealthProvider.notifier),
  ),
);
