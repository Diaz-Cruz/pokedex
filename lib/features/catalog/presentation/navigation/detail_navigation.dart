import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

// '/catalog/pokemon/26' → '/catalog/pokemon/10100', sin salir de la rama actual.
String detailPathFor(BuildContext context, int id) {
  final path = GoRouterState.of(context).uri.path;
  return path.replaceFirst(RegExp(r'/pokemon/\d+$'), '/pokemon/$id');
}
