import 'package:flutter/widgets.dart';

// Clases de tamaño de ventana de Material 3. Se decide por el ancho de la
// ventana y no por el dispositivo: un teléfono girado también cambia.
enum WindowSize {
  compact, // menos de 600 dp: teléfonos en vertical
  medium, // 600 a 839 dp: teléfonos en horizontal, tabletas pequeñas
  expanded; // 840 dp o más: tabletas, escritorio

  static WindowSize of(BuildContext context) {
    // sizeOf solo reconstruye cuando cambia el tamaño, no con el teclado ni
    // con otros datos de MediaQuery.
    final width = MediaQuery.sizeOf(context).width;
    if (width < 600) return WindowSize.compact;
    if (width < 840) return WindowSize.medium;
    return WindowSize.expanded;
  }
}

// Limita el ancho del contenido de lectura: en una pantalla grande queda
// centrado en lugar de estirarse de lado a lado.
class ReadableWidth extends StatelessWidget {
  const ReadableWidth({super.key, required this.child, this.maxWidth = 720});

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: child,
    ),
  );
}
