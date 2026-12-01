import 'package:flutter/material.dart';

import '../format/pokemon_format.dart';
import '../format/type_colors.dart';

class TypeChip extends StatelessWidget {
  const TypeChip(this.type, {super.key, this.color});

  final String type;

  // Con color: chip translúcido para ir sobre un fondo ya coloreado.
  // Sin color: chip relleno con el color del tipo.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelSmall;
    final tint = color;

    final Color background;
    final Color foreground;
    if (tint != null) {
      background = tint.withValues(alpha: 0.2);
      foreground = tint;
    } else {
      background = typeColors[type] ?? Colors.grey;
      foreground =
          ThemeData.estimateBrightnessForColor(background) == Brightness.dark
          ? Colors.white
          : Colors.black87;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        formatApiName(type),
        style: style?.copyWith(color: foreground),
      ),
    );
  }
}
