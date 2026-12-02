@Tags(['network'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:graphql/client.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pokedex/core/network/api_health.dart';
import 'package:pokedex/core/network/graphql_client_provider.dart';
import 'package:pokedex/core/network/graphql_gateway.dart';
import 'package:pokedex/features/catalog/data/datasources/catalog_remote_data_source.dart';

void main() {
  test('PokeAPI responde una página real', () async {
    final client = GraphQLClient(
      link: HttpLink(pokeApiGraphqlUrl),
      cache: GraphQLCache(),
    );
    final container = ProviderContainer.test();
    final gateway = GraphQLGateway(
      client,
      isApiDown: () => false,
      health: container.read(apiHealthProvider.notifier),
    );
    final page = await CatalogRemoteDataSource(
      gateway,
    ).fetchPage(limit: 3, offset: 0);

    expect(page.pokemon.map((p) => p.name), [
      'bulbasaur',
      'ivysaur',
      'venusaur',
    ]);
    expect(page.total, greaterThan(1000));
  });
}
