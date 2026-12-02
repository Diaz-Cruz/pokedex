import 'package:flutter/material.dart';

// Verde y ámbar para estados (en línea, acierto, sincronizando). Hay un par
// por tema porque el mismo tono no se lee igual sobre blanco que sobre negro.
// Siempre acompañan a un icono y a un texto: nunca informan solos.
abstract final class StatusColors {
  static Color ok(Brightness b) =>
      b == Brightness.light ? const Color(0xFF1A7F37) : const Color(0xFF56D364);

  static Color warning(Brightness b) =>
      b == Brightness.light ? const Color(0xFF9A6700) : const Color(0xFFE3B341);
}
