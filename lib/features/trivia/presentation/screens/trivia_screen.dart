import 'package:flutter/material.dart';

import '../../../../core/ui/empty_state_view.dart';

class TriviaScreen extends StatelessWidget {
  const TriviaScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Trivia')),
    body: const EmptyStateView(
      icon: Icons.quiz_outlined,
      message: 'La trivia estará disponible pronto.',
    ),
  );
}
