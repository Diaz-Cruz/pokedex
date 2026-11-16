import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:graphql/client.dart';

const pokeApiGraphqlUrl = 'https://graphql.pokeapi.co/v1beta2';

final graphqlClientProvider = Provider<GraphQLClient>((ref) {
  return GraphQLClient(
    link: HttpLink(pokeApiGraphqlUrl),
    cache: GraphQLCache(),
    defaultPolicies: DefaultPolicies(
      query: Policies(fetch: FetchPolicy.noCache),
    ),
  );
});
