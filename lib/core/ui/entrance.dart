import 'package:flutter/material.dart';

// Entrada de un elemento: aparece con un fundido y sube un poco. Con [index]
// los elementos de una lista entran uno tras otro. Si el sistema tiene
// «quitar animaciones» activo, se devuelve el elemento tal cual.
Widget entrance(BuildContext context, Widget child, {int index = 0}) {
  if (MediaQuery.disableAnimationsOf(context)) return child;
  return _Entrance(index: index, child: child);
}

class _Entrance extends StatefulWidget {
  const _Entrance({required this.index, required this.child});

  final int index;
  final Widget child;

  @override
  State<_Entrance> createState() => _EntranceState();
}

class _EntranceState extends State<_Entrance>
    with SingleTickerProviderStateMixin {
  static const _step = 40;
  static const _length = 260;

  // La espera va dentro de la propia animación (un tramo inicial quieto),
  // sin temporizadores sueltos que haya que cancelar.
  late final _controller = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: _step * widget.index + _length),
  )..forward();

  late final _curve = CurvedAnimation(
    parent: _controller,
    curve: Interval(
      _step * widget.index / (_step * widget.index + _length),
      1,
      curve: Curves.easeOutCubic,
    ),
  );

  @override
  void dispose() {
    _curve.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: _curve,
    // El lector de pantalla no espera al fundido para encontrar el elemento.
    alwaysIncludeSemantics: true,
    child: SlideTransition(
      // Desplazamiento corto, relativo al alto del propio elemento.
      position: Tween(
        begin: const Offset(0, 0.06),
        end: Offset.zero,
      ).animate(_curve),
      child: widget.child,
    ),
  );
}
