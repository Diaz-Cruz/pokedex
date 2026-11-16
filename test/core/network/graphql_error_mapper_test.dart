import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:graphql/client.dart';
import 'package:pokedex/core/network/graphql_error_mapper.dart';
import 'package:pokedex/core/network/remote_exception.dart';

void main() {
  test('un fallo de socket sale como NoNetworkException', () {
    final error = OperationException(
      linkException: const ServerException(
        originalException: SocketException('Failed host lookup'),
      ),
    );

    expect(mapOperationException(error), isA<NoNetworkException>());
  });

  test('un fallo de transporte desconocido sale como ServerErrorException', () {
    final error = OperationException(linkException: const ServerException());

    expect(mapOperationException(error), isA<ServerErrorException>());
  });

  test('un error GraphQL sale como GraphQLQueryException', () {
    final error = OperationException(
      graphqlErrors: const [GraphQLError(message: 'campo desconocido')],
    );

    expect(mapOperationException(error), isA<GraphQLQueryException>());
  });
}
