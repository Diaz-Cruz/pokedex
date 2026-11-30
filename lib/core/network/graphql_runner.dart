import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:graphql/client.dart';

import 'graphql_error_mapper.dart';
import 'remote_exception.dart';

Future<Map<String, dynamic>> runQuery(
  GraphQLClient client, {
  required String operation,
  required String document,
  Map<String, dynamic> variables = const {},
  Duration timeout = const Duration(seconds: 20),
}) async {
  debugPrint('[graphql] $operation $variables');

  final QueryResult<Object?> result;
  try {
    result = await client
        .query(QueryOptions(document: gql(document), variables: variables))
        .timeout(timeout);
  } on TimeoutException {
    throw const RemoteTimeoutException();
  }

  if (result.hasException) throw mapOperationException(result.exception!);

  final data = result.data;
  if (data == null) {
    throw const InvalidDataException('respuesta sin campo data');
  }
  return data;
}
