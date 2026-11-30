const pokemonDetailQuery = r'''
query PokemonDetail($id: Int!) {
  pokemon(where: {id: {_eq: $id}}) {
    id
    name
    height
    weight
    is_default
    pokemonsprites { sprites }
    pokemontypes(order_by: {slot: asc}) { slot type { id name } }
    pokemonstats { base_stat stat { name } }
    pokemonabilities(order_by: {slot: asc}) {
      slot
      is_hidden
      ability {
        id
        name
        abilityeffecttexts(where: {language_id: {_eq: 9}}) { short_effect }
      }
    }
    pokemonmoves {
      level
      move { id name }
      movelearnmethod { name }
      versiongroup { id name }
    }
    pokemongameindices { version { name } }
    pokemonspecy {
      id
      generation_id
      evolution_chain_id
      pokemonegggroups { egggroup { name } }
      pokemons(order_by: {id: asc}) { id name is_default }
      evolutionchain {
        pokemonspecies(order_by: {id: asc}) {
          id
          name
          evolves_from_species_id
          pokemonevolutions {
            evolutiontrigger { name }
            min_level
            min_happiness
            time_of_day
            item { name }
          }
        }
      }
    }
  }
}
''';

// 18 × 18 = 324 filas. Se pide una sola vez.
const typeEfficacyQuery = r'''
query TypeEfficacy {
  typeefficacy { damage_type_id target_type_id damage_factor }
}
''';
