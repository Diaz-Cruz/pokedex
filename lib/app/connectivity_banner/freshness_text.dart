import 'package:flutter/material.dart';

String freshnessText(
  BuildContext context,
  DateTime? lastSuccessAt, {
  required bool syncing,
}) {
  if (syncing) return 'Sincronizando… puedes seguir navegando';
  if (lastSuccessAt == null) return 'Sin datos sincronizados todavía';

  final last = lastSuccessAt.toLocal();
  final now = DateTime.now();
  final time = TimeOfDay.fromDateTime(last).format(context);
  final sameDay =
      last.year == now.year && last.month == now.month && last.day == now.day;

  return sameDay
      ? 'Datos locales · última sync $time'
      : 'Datos locales · última sync ${last.day}/${last.month} $time';
}
