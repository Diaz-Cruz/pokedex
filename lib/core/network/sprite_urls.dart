String officialArtworkUrl(int id) =>
    'https://raw.githubusercontent.com/PokeAPI/sprites/master/'
    'sprites/pokemon/other/official-artwork/$id.png';

// Sprite animado (GIF). Sale del mismo repositorio de GitHub que el artwork,
// así que no gasta peticiones de PokeAPI. No existe para todos los Pokémon.
String animatedSpriteUrl(int id, {bool shiny = false}) =>
    'https://raw.githubusercontent.com/PokeAPI/sprites/master/'
    'sprites/pokemon/other/showdown/${shiny ? 'shiny/' : ''}$id.gif';
