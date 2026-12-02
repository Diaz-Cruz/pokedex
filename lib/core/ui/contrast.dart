import 'dart:math';

import 'package:flutter/material.dart';

// Razón de contraste WCAG 2.1 entre dos colores: de 1 (iguales) a 21 (blanco
// sobre negro).
double contrastRatio(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  return (max(la, lb) + 0.05) / (min(la, lb) + 0.05);
}

// Blanco o negro, el que más contraste tenga con el fondo. Las dos curvas se
// cruzan en 4,58:1, así que el elegido nunca baja de ahí: cumple el 4,5:1 con
// cualquier color.
Color readableOn(Color background) =>
    contrastRatio(Colors.white, background) >=
        contrastRatio(Colors.black, background)
    ? Colors.white
    : Colors.black;

// Mueve el color lo justo para que contraste 4,5:1 con [other]: lo oscurece
// si el otro es claro y lo aclara si es oscuro. Si ya cumple, no lo toca.
Color contrastingWith(Color color, Color other, {double min = 4.5}) {
  final target = other.computeLuminance() > 0.18 ? Colors.black : Colors.white;
  var c = color;
  for (var t = 0.05; contrastRatio(c, other) < min && t <= 1; t += 0.05) {
    c = Color.lerp(color, target, t)!;
  }
  return c;
}

// Oscurece el color lo justo para que el texto blanco encima llegue a 4,5:1.
Color darkenForWhiteText(Color color) => contrastingWith(color, Colors.white);
