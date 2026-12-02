import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../format/type_colors.dart';

// Icono de un tipo, de assets/types (va dentro de la app: no necesita red).
// Cada archivo trae la figura en blanco y, algunos, recortes en negro: aquí
// se cambian por los colores que toquen según dónde se dibuje.
class TypeIcon extends StatelessWidget {
  const TypeIcon(
    this.type, {
    super.key,
    required this.size,
    required this.color,
    this.cutoutColor,
  });

  final String type;
  final double size;
  final Color color;

  // Color de los recortes interiores: el del fondo sobre el que va el icono.
  final Color? cutoutColor;

  @override
  Widget build(BuildContext context) {
    // Un tipo que no esté en la lista no tiene archivo: no se dibuja nada.
    if (!typeColors.containsKey(type)) return SizedBox.square(dimension: size);

    return ExcludeSemantics(
      child: SvgPicture(
        SvgAssetLoader(
          'assets/types/$type.svg',
          colorMapper: _TwoTone(color, cutoutColor ?? Colors.transparent),
        ),
        width: size,
        height: size,
      ),
    );
  }
}

class _TwoTone extends ColorMapper {
  const _TwoTone(this.shape, this.cutout);

  final Color shape;
  final Color cutout;

  @override
  Color substitute(
    String? id,
    String elementName,
    String attributeName,
    Color color,
  ) => color.computeLuminance() > 0.5 ? shape : cutout;

  // Con igualdad por valor el icono ya convertido se reutiliza de la caché.
  @override
  bool operator ==(Object other) =>
      other is _TwoTone && other.shape == shape && other.cutout == cutout;

  @override
  int get hashCode => Object.hash(shape, cutout);
}
