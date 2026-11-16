const catalogPageQuery = r'''
query CatalogPage($limit: Int!, $offset: Int!) {
  pokemon(
    limit: $limit
    offset: $offset
    order_by: {id: asc}
    where: {is_default: {_eq: true}}
  ) {
    id
    name
    pokemonspecy { generation_id }
    pokemontypes(order_by: {slot: asc}) { slot type { id name } }
    pokemonstats { base_stat }
  }
  pokemon_aggregate(where: {is_default: {_eq: true}}) {
    aggregate { count }
  }
}
''';

const catalogPageSize = 200;
