import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:graphql/client.dart';

import '../../../../core/network/graphql_client_provider.dart';
import '../../../../core/network/graphql_error_mapper.dart';
import '../../../../core/network/remote_exception.dart';
import '../dto/catalog_page_dto.dart';
import 'catalog_queries.dart';

class CatalogRemoteDataSource {
  CatalogRemoteDataSource(this._client);

  final GraphQLClient _client;

  static const timeout = Duration(seconds: 20);

  Future<CatalogPageDto> fetchPage({
    required int limit,
    required int offset,
  }) async {
    debugPrint('[graphql] CatalogPage limit=$limit offset=$offset');

    final QueryResult<Object?> result;
    try {
      result = await _client
          .query(
            QueryOptions(
              document: gql(catalogPageQuery),
              variables: {'limit': limit, 'offset': offset},
            ),
          )
          .timeout(timeout);
    } on TimeoutException {
      throw const RemoteTimeoutException();
    }

    if (result.hasException) {
      throw mapOperationException(result.exception!);
    }

    final data = result.data;
    if (data == null) {
      throw const InvalidDataException('respuesta sin campo data');
    }

    try {
      return CatalogPageDto.fromJson(data);
    } on FormatException catch (e) {
      throw InvalidDataException(e.message);
    } on TypeError catch (e) {
      throw InvalidDataException('forma inesperada: $e');
    }
  }
}

final catalogRemoteDataSourceProvider = Provider<CatalogRemoteDataSource>(
  (ref) => CatalogRemoteDataSource(ref.watch(graphqlClientProvider)),
);
