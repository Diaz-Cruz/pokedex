import 'package:flutter/material.dart';

import '../../../../core/ui/contrast.dart';
import '../format/pokemon_format.dart';
import '../format/type_colors.dart';
import 'type_icon.dart';

class TypeChip extends StatelessWidget {
  const TypeChip(this.type, {super.key, this.color});

  final String type;

  // Con color: chip translúcido para ir sobre un fondo ya coloreado; el
  // color es el del texto. Sin color: chip relleno con el color del tipo.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelSmall;
    final tint = color;

    final Color background;
    final Color foreground;
    if (tint != null) {
      // El velo va en el tono contrario al texto: aleja el fondo del color
      // de la letra, así que el contraste solo puede subir.
      background = readableOn(tint).withValues(alpha: 0.2);
      foreground = tint;
    } else {
      background = typeColors[type] ?? Colors.grey;
      foreground = readableOn(background);
    }
    // El icono crece con la letra para no quedar diminuto al ampliarla.
    final iconSize = MediaQuery.textScalerOf(context).scale(12);

    return Container(
      padding: const EdgeInsets.fromLTRB(6, 2, 10, 2),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Acompaña al nombre, no lo sustituye.
          TypeIcon(type, size: iconSize, color: foreground),
          const SizedBox(width: 4),
          Text(formatApiName(type), style: style?.copyWith(color: foreground)),
        ],
      ),
    );
  }
}
