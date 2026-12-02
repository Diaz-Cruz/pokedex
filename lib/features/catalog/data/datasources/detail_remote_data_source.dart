import 'dart:isolate';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/graphql_gateway.dart';
import '../../../../core/network/remote_exception.dart';
import '../dto/pokemon_detail_dto.dart';
import 'detail_queries.dart';

class DetailRemoteDataSource {
  DetailRemoteDataSource(this._gateway);

  final GraphQLGateway _gateway;

  Future<PokemonDetailDto> fetchDetail(int id) async {
    final data = await _gateway.run(
      operation: 'PokemonDetail',
      document: pokemonDetailQuery,
      variables: {'id': id},
    );
    return _parse(() => PokemonDetailDto.fromResponse(data));
  }

  Future<List<TypeEfficacyDto>> fetchTypeEfficacy() async {
    final data = await _gateway.run(
      operation: 'TypeEfficacy',
      document: typeEfficacyQuery,
    );
    return _parse(() => TypeEfficacyDto.listFromResponse(data));
  }
}

// La respuesta puede pesar cientos de KB: se parsea fuera del hilo de la UI.
Future<T> _parse<T>(T Function() parse) async {
  try {
    return await Isolate.run(parse);
  } on FormatException catch (e) {
    throw InvalidDataException(e.message);
  } on TypeError catch (e) {
    throw InvalidDataException('forma inesperada: $e');
  } on RemoteError catch (e) {
    throw InvalidDataException('error al parsear: $e');
  }
}

final detailRemoteDataSourceProvider = Provider<DetailRemoteDataSource>(
  (ref) => DetailRemoteDataSource(ref.watch(graphqlGatewayProvider)),
);
