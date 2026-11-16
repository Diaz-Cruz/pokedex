import 'package:flutter/material.dart';

import '../format/pokemon_format.dart';
import '../format/type_colors.dart';

class TypeChip extends StatelessWidget {
  const TypeChip(this.type, {super.key});

  final String type;

  @override
  Widget build(BuildContext context) {
    final background = typeColors[type] ?? Colors.grey;
    final foreground =
        ThemeData.estimateBrightnessForColor(background) == Brightness.dark
        ? Colors.white
        : Colors.black;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        formatApiName(type),
        style: Theme.of(
          context,
        ).textTheme.labelSmall?.copyWith(color: foreground),
      ),
    );
  }
}
