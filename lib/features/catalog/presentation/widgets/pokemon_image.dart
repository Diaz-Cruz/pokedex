import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../../../core/images/pokemon_image_cache.dart';

class PokemonImage extends StatelessWidget {
  const PokemonImage({
    super.key,
    required this.url,
    this.size = 56,
    this.heroTag,
    this.semanticLabel,
  });

  final String? url;
  final double size;
  final Object? heroTag;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final image = _buildImage(context);
    final labelled = semanticLabel == null
        ? image
        : Semantics(image: true, label: semanticLabel, child: image);
    final tag = heroTag;
    return tag == null ? labelled : Hero(tag: tag, child: labelled);
  }

  Widget _buildImage(BuildContext context) {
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

class _Fallback extends StatelessWidget {
  const _Fallback({required this.size});
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        shape: BoxShape.circle,
      ),
      child: Icon(
        Icons.image_not_supported_outlined,
        size: size * 0.45,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    );
  }
}
