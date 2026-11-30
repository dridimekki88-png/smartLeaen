import 'package:flutter/material.dart';
import '../models.dart';

/// Affichage d'une question à choix multiples (quiz + test de positionnement).
class QuestionView extends StatelessWidget {
  final Question q;
  final int? selected;
  final bool reveal;
  final ValueChanged<int> onPick;
  const QuestionView({super.key, required this.q, required this.onPick, this.selected, this.reveal = false});

  Color? _bg(int k) {
    if (!reveal || selected == null) return null;
    if (k == q.answer) return const Color(0x4022C55E);
    return k == selected ? const Color(0x40EF4444) : null;
  }

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(q.text, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 16),
        for (var k = 0; k < q.choices.length; k++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                  backgroundColor: _bg(k), padding: const EdgeInsets.all(16), alignment: Alignment.centerLeft),
              onPressed: selected == null ? () => onPick(k) : null,
              child: Text(q.choices[k]),
            ),
          ),
      ]);
}
