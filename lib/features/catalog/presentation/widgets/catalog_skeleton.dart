import 'package:flutter/material.dart';

import '../../../../core/ui/insets.dart';
import '../../../../core/ui/pokeball.dart';
import 'pokemon_grid.dart';

// Carga con la forma de lo que va a aparecer: la misma cuadrícula, con
// tarjetas vacías.
class CatalogSkeleton extends StatefulWidget {
  const CatalogSkeleton({super.key});

  @override
  State<CatalogSkeleton> createState() => _CatalogSkeletonState();
}

class _CatalogSkeletonState extends State<CatalogSkeleton>
    with SingleTickerProviderStateMixin {
  late final _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Con «quitar animaciones» activo en el sistema, el esqueleto queda
    // quieto.
    if (MediaQuery.disableAnimationsOf(context)) {
      _pulse.stop();
    } else if (!_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    // Sin esto el controlador seguiría corriendo con el widget ya destruido.
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    Widget bar(double width, double height) => Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(6),
      ),
    );

    // En el primer frame de la app la ventana aún mide cero, y una
    // cuadrícula sin ancho no se puede repartir.
    if (MediaQuery.sizeOf(context).width <= Insets.m * 2) {
      return const SizedBox.shrink();
    }

    final grid = GridView.builder(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(Insets.m),
      gridDelegate: pokemonGridDelegate(context),
      itemCount: 12,
      itemBuilder: (_, _) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  bar(72, 16),
                  const SizedBox(height: Insets.s),
                  bar(48, 12),
                ],
              ),
            ),
            // Donde irá la imagen del Pokémon.
            Pokeball(size: 48, color: scheme.surfaceContainerLowest),
          ],
        ),
      ),
    );

    // Para el lector de pantalla es una sola frase, no doce bloques vacíos.
    return Semantics(
      label: 'Cargando el catálogo',
      excludeSemantics: true,
      child: FadeTransition(
        opacity: Tween(begin: 1.0, end: 0.45).animate(_pulse),
        child: grid,
      ),
    );
  }
}
