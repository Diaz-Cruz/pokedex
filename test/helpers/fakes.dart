import 'package:pokedex/core/network/remote_exception.dart';
import 'package:pokedex/features/catalog/data/datasources/catalog_remote_data_source.dart';
import 'package:pokedex/features/catalog/data/dto/catalog_page_dto.dart';

class FakeRemote implements CatalogRemoteDataSource {
  FakeRemote(this.all);

  final List<PokemonDto> all;
  final requestedOffsets = <int>[];
  int? failAtOffset;
  // Fallos que se lanzan, uno por petición, antes de volver a responder bien.
  final failures = <RemoteException>[];

  @override
  Future<CatalogPageDto> fetchPage({
    required int limit,
    required int offset,
  }) async {
    requestedOffsets.add(offset);
    if (failures.isNotEmpty) throw failures.removeAt(0);
    if (offset == failAtOffset) throw const NoNetworkException();
    return CatalogPageDto(
      pokemon: all.skip(offset).take(limit).toList(),
      total: all.length,
    );
  }
}

PokemonDto dto(int id) => PokemonDto(
  id: id,
  name: 'pokemon-$id',
  generationId: 1,
  baseStatTotal: 300,
  types: [
    TypeSlotDto(
      slot: 1,
      typeId: id.isEven ? 10 : 11,
      typeName: id.isEven ? 'fire' : 'water',
    ),
  ],
);
