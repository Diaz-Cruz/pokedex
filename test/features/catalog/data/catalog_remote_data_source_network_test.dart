@Tags(['network'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:graphql/client.dart';
import 'package:pokedex/core/network/graphql_client_provider.dart';
import 'package:pokedex/features/catalog/data/datasources/catalog_remote_data_source.dart';

void main() {
  test('PokeAPI responde una página real', () async {
    final client = GraphQLClient(
      link: HttpLink(pokeApiGraphqlUrl),
      cache: GraphQLCache(),
    );
    final page = await CatalogRemoteDataSource(
      client,
    ).fetchPage(limit: 3, offset: 0);

    expect(page.pokemon.map((p) => p.name), [
      'bulbasaur',
      'ivysaur',
      'venusaur',
    ]);
    expect(page.total, greaterThan(1000));
  });
}
