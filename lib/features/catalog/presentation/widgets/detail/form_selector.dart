import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../domain/pokemon_detail.dart';
import '../../format/pokemon_format.dart';
import '../../navigation/detail_navigation.dart';

class FormSelector extends StatelessWidget {
  const FormSelector({super.key, required this.forms, required this.currentId});

  final List<PokemonForm> forms;
  final int currentId;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final f in forms)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(f.isDefault ? 'Normal' : formatApiName(f.name)),
                selected: f.id == currentId,
                // Una forma es otro Pokémon: se reemplaza la ruta, así Atrás
                // vuelve al catálogo y no a la forma anterior.
                onSelected: (_) {
                  if (f.id != currentId) {
                    context.replace(detailPathFor(context, f.id));
                  }
                },
              ),
            ),
        ],
      ),
    );
  }
}
