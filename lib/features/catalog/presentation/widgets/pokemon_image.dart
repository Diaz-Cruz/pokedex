import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../../../core/images/pokemon_image_cache.dart';
import '../../../../core/ui/pokeball.dart';

class PokemonImage extends StatelessWidget {
  const PokemonImage({
    super.key,
    required this.url,
    this.animatedUrl,
    this.size = 56,
    this.heroTag,
    this.semanticLabel,
  });

  final String? url;

  // Sprite animado opcional. Si no existe, no hay red o el sistema tiene
  // «quitar animaciones» activo, se dibuja la imagen fija de [url].
  final String? animatedUrl;
  final double size;
  final Object? heroTag;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final image = _buildAnimated(context) ?? _buildStill(context);
    final labelled = semanticLabel == null
        ? image
        : Semantics(image: true, label: semanticLabel, child: image);
    final tag = heroTag;
    return tag == null ? labelled : Hero(tag: tag, child: labelled);
  }

  Widget? _buildAnimated(BuildContext context) {
    final animated = animatedUrl;
    if (animated == null || MediaQuery.disableAnimationsOf(context)) {
      return null;
    }
    final still = _buildStill(context);
    // Sin memCacheWidth: reescalar un GIF en la caché lo deja en un solo
    // fotograma. Son sprites pequeños, así que se amplían sin suavizar para
    // que el pixel art no salga borroso.
    return SizedBox.square(
      dimension: size,
      child: CachedNetworkImage(
        imageUrl: animated,
        cacheManager: pokemonImageCache,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.none,
        placeholder: (_, _) => still,
        errorWidget: (_, _, _) => still,
      ),
    );
  }

  Widget _buildStill(BuildContext context) {
    final url = this.url;
    if (url == null) return _Fallback(size: size);

    final cacheWidth = (size * MediaQuery.devicePixelRatioOf(context)).round();

    return CachedNetworkImage(
      imageUrl: url,
      cacheManager: pokemonImageCache,
      width: size,
      height: size,
      memCacheWidth: cacheWidth,
      placeholder: (_, _) => SizedBox.square(dimension: size),
      errorWidget: (_, _, _) => _Fallback(size: size),
    );
  }
}

// Sin imagen: una Pokébola tenue en su lugar.
class _Fallback extends StatelessWidget {
  const _Fallback({required this.size});
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox.square(
      dimension: size,
      child: Center(
        child: Pokeball(size: size * 0.6, color: scheme.outline),
      ),
    );
  }
}
