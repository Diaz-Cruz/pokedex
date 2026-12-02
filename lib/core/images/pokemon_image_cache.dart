import 'package:flutter_cache_manager/flutter_cache_manager.dart';

// Caché en disco de las imágenes de Pokémon (artwork, sprites y shiny de los
// que se han visto). Vive en el directorio de caché de la app.
// Límite: 3 000 archivos; al superarlo se borran los menos usados.
// Vigencia: 365 días; el artwork de un Pokémon no cambia.
final pokemonImageCache = CacheManager(
  Config(
    'pokemon_images',
    stalePeriod: const Duration(days: 365),
    maxNrOfCacheObjects: 3000,
  ),
);
