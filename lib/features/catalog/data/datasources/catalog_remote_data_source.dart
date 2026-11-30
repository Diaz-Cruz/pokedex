import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:graphql/client.dart';

import '../../../../core/network/graphql_client_provider.dart';
import '../../../../core/network/graphql_runner.dart';
import '../../../../core/network/remote_exception.dart';
import '../dto/catalog_page_dto.dart';
import 'catalog_queries.dart';

class CatalogRemoteDataSource {
  CatalogRemoteDataSource(this._client);

  final GraphQLClient _client;

  Future<CatalogPageDto> fetchPage({
    required int limit,
    required int offset,
  }) async {
    final data = await runQuery(
      _client,
      operation: 'CatalogPage',
      document: catalogPageQuery,
      variables: {'limit': limit, 'offset': offset},
    );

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
