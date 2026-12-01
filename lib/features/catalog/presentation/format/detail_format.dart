import '../../domain/pokemon_detail.dart';
import 'pokemon_format.dart';

const _statLabels = {
  'hp': 'PS',
  'attack': 'Ataque',
  'defense': 'Defensa',
  'special-attack': 'At. esp.',
  'special-defense': 'Def. esp.',
  'speed': 'Velocidad',
};

String statLabel(String apiName) =>
    _statLabels[apiName] ?? formatApiName(apiName);

// Porcentaje respecto a 255, el máximo de una estadística base.
String statValueText(PokemonStat s) =>
    '${s.value} · ${(s.ratio * 100).round()} %';

String formatHeight(double meters) => '${meters.toStringAsFixed(1)} m';
String formatWeight(double kg) => '${kg.toStringAsFixed(1)} kg';

// Corta en el último espacio antes de [max] para no partir una palabra.
String summarize(String text, {int max = 150}) {
  final clean = text.replaceAll(RegExp(r'\s+'), ' ').trim();
  if (clean.length <= max) return clean;
  final cut = clean.lastIndexOf(' ', max - 1);
  return '${clean.substring(0, cut > 0 ? cut : max - 1)}…';
}

// Los casos se evalúan en orden: nivel, amistad, y si no, subir de nivel.
String evolutionTriggerText(EvolutionStep step) {
  final base = switch (step.trigger) {
    'level-up' when step.minLevel != null => 'Nivel ${step.minLevel}',
    'level-up' when step.minHappiness != null => 'Amistad',
    'level-up' => 'Subir de nivel',
    'use-item' => 'Usar ${formatApiName(step.item ?? 'objeto')}',
    'trade' => 'Intercambio',
    null => '',
    final other => formatApiName(other),
  };
  final time = switch (step.timeOfDay) {
    'day' => ' (de día)',
    'night' => ' (de noche)',
    _ => '',
  };
  return '$base$time';
}

// El orden del mapa es el orden del selector.
const moveMethods = {
  'level-up': 'Nivel',
  'machine': 'MT',
  'tutor': 'Tutor',
  'egg': 'Huevo',
};
