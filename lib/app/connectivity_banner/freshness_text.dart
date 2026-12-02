import 'package:flutter/material.dart';

// Solo la vigencia de los datos: cuándo fue la última sincronización.
String freshnessText(BuildContext context, DateTime? lastSuccessAt) {
  if (lastSuccessAt == null) return 'sin datos sincronizados todavía';

  final last = lastSuccessAt.toLocal();
  final now = DateTime.now();
  final time = TimeOfDay.fromDateTime(last).format(context);
  final sameDay =
      last.year == now.year && last.month == now.month && last.day == now.day;

  return sameDay
      ? 'última sync $time'
      : 'última sync ${last.day}/${last.month} $time';
}
