import 'package:flutter/material.dart';

import '../format/pokemon_format.dart';

class PokemonDetailScreen extends StatelessWidget {
  const PokemonDetailScreen({super.key, required this.pokemonId});

  final int pokemonId;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(formatDexNumber(pokemonId))),
    body: const Center(child: Text('Detalle en construcción.')),
  );
}
