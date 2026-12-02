import 'package:flutter/material.dart';

import '../../../../../core/ui/insets.dart';

// Cada sección del detalle va en su tarjeta, con el título como encabezado
// para el lector de pantalla.
class DetailSection extends StatelessWidget {
  const DetailSection({super.key, required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(Insets.m, Insets.m, Insets.m, 0),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(Insets.m),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              const SizedBox(height: Insets.m),
              child,
            ],
          ),
        ),
      ),
    );
  }
}
