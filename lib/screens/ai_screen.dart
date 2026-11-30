import 'package:flutter/material.dart';
import '../data/db.dart';
import '../data/quizzes.dart';
import '../models.dart';
import '../services/prefs.dart';
import '../services/quiz_ai.dart';
import '../widgets/course_card.dart';
import '../widgets/question_view.dart';
import '../widgets/ui.dart';

/// Bonus : test de positionnement (15 questions mélangées de tous les cours) + parcours personnalisé.
class AiScreen extends StatefulWidget {
  const AiScreen({super.key});
  @override
  State<AiScreen> createState() => _AiScreenState();
}

class _AiScreenState extends State<AiScreen> {
  List<MapEntry<String, Question>> _test = [];
  final Map<String, int> _ok = {};
  Map<String, double> _ratio = {};
  List<Course> _reco = [];
  String? _level;
  bool _go = false, _loading = false;
  int _i = 0;

  /// Génère le test à partir des cours existants (IA), sinon quiz hors-ligne.
  Future<void> _start() async {
    setState(() => _loading = true);
    List<MapEntry<String, Question>> test;
    try {
      test = await QuizAi.mixed(await AppDb.courses(), n: 15);
    } catch (e) {
      test = Quizzes.placement;
      if (mounted) snack(context, 'Test IA indisponible ($e) : test hors-ligne', error: true);
    }
    if (!mounted) return;
    setState(() {
      _test = test;
      _ok.clear();
      _i = 0;
      _go = true;
      _loading = false;
    });
  }

  Future<void> _answer(int k) async {
    final e = _test[_i];
    if (k == e.value.answer) _ok[e.key] = (_ok[e.key] ?? 0) + 1;
    if (_i < _test.length - 1) {
      setState(() => _i++);
      return;
    }
    await _finish();
  }

  Future<void> _finish() async {
    try {
      final total = <String, int>{};
      for (final e in _test) {
        total[e.key] = (total[e.key] ?? 0) + 1;
      }
      _ratio = {for (final t in total.keys) t: (_ok[t] ?? 0) / total[t]!};
      final avg = _ok.values.fold(0, (a, b) => a + b) / _test.length;
      final level = avg >= 0.75 ? 'Avancé' : (avg >= 0.4 ? 'Intermédiaire' : 'Débutant');
      const order = ['Débutant', 'Intermédiaire', 'Avancé'];
      final weak = _ratio.entries.where((e) => e.value < 0.5).map((e) => e.key).toSet();
      int rank(Course c) => (weak.contains(c.category) ? 0 : 10) + (order.indexOf(c.level) - order.indexOf(level)).abs();
      final reco = [...await AppDb.courses()]..sort((a, b) => rank(a).compareTo(rank(b)));
      await Prefs.setLevel(level);
      if (!mounted) return;
      setState(() {
        _level = level;
        _reco = reco.take(4).toList();
      });
    } catch (e) {
      if (mounted) snack(context, 'Erreur : $e', error: true);
    }
  }

  void _restart() => setState(() {
    _ok.clear();
    _level = null;
    _go = false;
    _i = 0;
  });

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Parcours IA')),
    body: _loading
        ? const Center(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        CircularProgressIndicator(),
        SizedBox(height: 16),
        Text('Création de ton test à partir des cours...'),
      ]),
    )
        : _level != null
        ? _results()
        : (_go ? _question() : _intro()),
  );

  Widget _intro() => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.auto_awesome, size: 72, color: Colors.amber),
        const SizedBox(height: 16),
        Text('Test de positionnement', style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 8),
        const Text(
          '15 questions mélangées issues de tous les cours, pour détecter ton niveau et te proposer un parcours personnalisé.',
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 20),
        FilledButton(onPressed: _start, child: const Text('Commencer')),
      ]),
    ),
  );

  Widget _question() => ListView(padding: const EdgeInsets.all(20), children: [
    LinearProgressIndicator(value: (_i + 1) / _test.length, minHeight: 8),
    const SizedBox(height: 8),
    Text('${_test[_i].key} · question ${_i + 1} / ${_test.length}'),
    const SizedBox(height: 16),
    QuestionView(key: ValueKey(_i), q: _test[_i].value, onPick: _answer),
  ]);

  Widget _results() => ListView(padding: const EdgeInsets.all(16), children: [
    Card(
      color: Theme.of(context).colorScheme.primaryContainer,
      child: ListTile(
        leading: const Icon(Icons.emoji_events, size: 36),
        title: Text('Niveau détecté : $_level'),
        subtitle: const Text('Ton niveau est mis à jour sur l\'accueil.'),
      ),
    ),
    const SizedBox(height: 8),
    for (final e in _ratio.entries)
      ListTile(
        title: Text(e.key),
        subtitle: LinearProgressIndicator(value: e.value, minHeight: 8),
        trailing: Text('${(e.value * 100).round()} %'),
      ),
    const Divider(),
    Text('Ton parcours personnalisé', style: Theme.of(context).textTheme.titleMedium),
    for (final c in _reco)
      CourseCard(course: c, onFav: () {}, onTap: () => Navigator.pushNamed(context, '/detail', arguments: c)),
    TextButton(onPressed: _restart, child: const Text('Refaire le test')),
  ]);
}