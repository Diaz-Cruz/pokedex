import 'package:pokedex/core/network/remote_exception.dart';
import 'package:pokedex/features/catalog/data/datasources/detail_remote_data_source.dart';
import 'package:pokedex/features/catalog/data/dto/catalog_page_dto.dart';
import 'package:pokedex/features/catalog/data/dto/pokemon_detail_dto.dart';

class FakeDetailRemote implements DetailRemoteDataSource {
  int detailCalls = 0;
  bool fail = false;
  PokemonDetailDto Function(int id) build = (id) => detailDto(id);

  @override
  Future<PokemonDetailDto> fetchDetail(int id) async {
    detailCalls++;
    if (fail) throw const NoNetworkException();
    return build(id);
  }

  @override
  Future<List<TypeEfficacyDto>> fetchTypeEfficacy() async => const [
    TypeEfficacyDto(5, 13, 200),
    TypeEfficacyDto(3, 13, 50),
  ];
}

const _thunderShock = MoveLearnDto(
  moveId: 84,
  moveName: 'thunder-shock',
  method: 'level-up',
  versionGroup: 'red-blue',
  versionGroupId: 1,
  level: 1,
);

PokemonDetailDto detailDto(int id, {List<FormDto> forms = const []}) =>
    PokemonDetailDto(
      id: id,
      name: 'pokemon-$id',
      speciesId: id,
      generationId: 1,
      isDefault: true,
      heightDm: 4,
      weightHg: 60,
      artworkUrl: null,
      shinyUrl: null,
      types: const [TypeSlotDto(slot: 1, typeId: 13, typeName: 'electric')],
      stats: const {
        'hp': 35,
        'attack': 55,
        'defense': 40,
        'special-attack': 50,
        'special-defense': 50,
        'speed': 90,
      },
      abilities: const [
        AbilitySlotDto(abilityId: 9, name: 'static', slot: 1, isHidden: false),
      ],
      // Duplicado a propósito.
      moves: const [_thunderShock, _thunderShock],
      eggGroups: const ['field'],
      games: const ['red'],
      evolutionChainId: 10,
      evolutionNodes: [
        EvolutionNodeDto(speciesId: id, chainId: 10, name: 'pokemon-$id'),
      ],
      forms: forms,
    );
