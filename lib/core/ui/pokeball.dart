import 'package:flutter/material.dart';

// Pokébola dibujada a mano: nítida a cualquier tamaño y con los colores que
// se le pasen, sin archivos de imagen. Es un adorno; no se anuncia.
class Pokeball extends StatelessWidget {
  const Pokeball({super.key, required this.size, required this.color});

  final double size;

  // Un solo color: la mitad de abajo y el botón quedan huecos.
  final Color color;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(size: Size.square(size), painter: _Painter(color)),
  );
}

class _Painter extends CustomPainter {
  const _Painter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2;
    final stroke = radius * 0.16;
    final fill = Paint()..color = color;
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;

    final inner = radius - stroke / 2;
    final button = radius * 0.34;
    final circle = Rect.fromCircle(center: center, radius: inner);

    // Mitad superior rellena, con el hueco del botón recortado. Se recorta
    // la forma y no se «borra» encima: borrar agujerearía también lo que
    // haya detrás de la Pokébola.
    final top = Path()
      ..addArc(circle, 3.14159265, 3.14159265)
      ..close();
    final hole = Path()
      ..addOval(Rect.fromCircle(center: center, radius: button));
    canvas.drawPath(Path.combine(PathOperation.difference, top, hole), fill);

    canvas.drawCircle(center, inner, line);
    // La banda central, a los dos lados del botón.
    canvas.drawLine(
      Offset(center.dx - inner, center.dy),
      Offset(center.dx - button, center.dy),
      line,
    );
    canvas.drawLine(
      Offset(center.dx + button, center.dy),
      Offset(center.dx + inner, center.dy),
      line,
    );
    canvas.drawCircle(center, radius * 0.24, line);
  }

  @override
  bool shouldRepaint(_Painter old) => old.color != color;
}
