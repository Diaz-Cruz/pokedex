import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../format/pokemon_format.dart';
import '../providers/detail_providers.dart';

class PokemonDetailScreen extends ConsumerStatefulWidget {
  const PokemonDetailScreen({super.key, required this.pokemonId});

  final int pokemonId;

  @override
  ConsumerState<PokemonDetailScreen> createState() =>
      _PokemonDetailScreenState();
}

class _PokemonDetailScreenState extends ConsumerState<PokemonDetailScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => unawaited(
        ref.read(detailRefreshProvider(widget.pokemonId).notifier).refresh(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final detail = ref.watch(pokemonDetailProvider(widget.pokemonId)).value;
    final failure = ref.watch(detailRefreshProvider(widget.pokemonId));

    final text = switch ((detail, failure)) {
      (null, null) => 'Descargando el detalle…',
      (null, final f?) => 'Error: ${f.runtimeType}',
      (final d?, _) => [
        '${d.name} · #${d.speciesId}',
        '${d.stats.length} estadísticas · total ${d.statTotal}',
        '${d.abilities.length} habilidades',
        'Evolución: ${d.evolution.map((e) => e.name).join(' → ')}',
        'Formas: ${d.forms.length}',
        'Débil a: ${d.matchups.entries.where((e) => e.value > 1).map((e) => '${e.key} ×${e.value}').join(', ')}',
      ].join('\n'),
    };

    return Scaffold(
      appBar: AppBar(title: Text(formatDexNumber(widget.pokemonId))),
      body: Padding(padding: const EdgeInsets.all(16), child: Text(text)),
    );
  }
}
