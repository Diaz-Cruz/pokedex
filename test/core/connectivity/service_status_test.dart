import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:graphql/client.dart';
import 'package:pokedex/core/connectivity/network_status.dart';
import 'package:pokedex/core/connectivity/service_status.dart';
import 'package:pokedex/core/debug/api_down_simulation.dart';
import 'package:pokedex/core/network/api_health.dart';
import 'package:pokedex/core/network/graphql_client_provider.dart';
import 'package:pokedex/core/network/graphql_gateway.dart';
import 'package:pokedex/core/network/remote_exception.dart';

void main() {
  test('nunca online sin respuesta real de la API', () {
    expect(
      combineStatus(NetworkStatus.online, ApiAvailability.unknown),
      ServiceStatus.checking,
    );
    expect(
      combineStatus(NetworkStatus.online, ApiAvailability.unavailable),
      ServiceStatus.unavailable,
    );
    expect(
      combineStatus(NetworkStatus.online, ApiAvailability.available),
      ServiceStatus.online,
    );
  });

  test('sin Internet la salud de la API ni se mira', () {
    for (final api in ApiAvailability.values) {
      expect(combineStatus(NetworkStatus.offline, api), ServiceStatus.offline);
      expect(
        combineStatus(NetworkStatus.checking, api),
        ServiceStatus.checking,
      );
    }
  });

  test('un fallo sin red no marca la API como caída', () {
    final container = ProviderContainer.test();
    final health = container.read(apiHealthProvider.notifier);

    health.reportSuccess();
    health.reportFailure(const NoNetworkException());
    expect(container.read(apiHealthProvider), ApiAvailability.unknown);

    health.reportFailure(const RateLimitedException());
    expect(container.read(apiHealthProvider), ApiAvailability.unavailable);
  });

  group('simulador de API caída', () {
    late ProviderContainer container;

    setUp(() {
      container = ProviderContainer.test(
        overrides: [
          // Con el simulador activo ninguna petición llega a este cliente.
          graphqlClientProvider.overrideWithValue(
            GraphQLClient(
              link: HttpLink('http://no-se-usa'),
              cache: GraphQLCache(),
            ),
          ),
        ],
      );
      container.read(apiDownSimulationProvider.notifier).set(true);
    });

    test('falla como un 503 y marca la API como no disponible', () async {
      await expectLater(
        container
            .read(graphqlGatewayProvider)
            .run(operation: 'X', document: 'query { __typename }'),
        throwsA(
          isA<ServerErrorException>().having(
            (e) => e.statusCode,
            'statusCode',
            503,
          ),
        ),
      );
      expect(container.read(apiHealthProvider), ApiAvailability.unavailable);
    });

    test('la comprobación de salud responde false sin lanzar', () async {
      expect(await container.read(graphqlGatewayProvider).checkHealth(), false);
      expect(container.read(apiHealthProvider), ApiAvailability.unavailable);
    });
  });
}
