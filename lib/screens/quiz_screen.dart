import 'package:flutter/material.dart';
import '../data/db.dart';
import '../data/quizzes.dart';
import '../models.dart';
import '../services/prefs.dart';
import '../services/quiz_ai.dart';
import '../widgets/question_view.dart';
import '../widgets/ui.dart';

class QuizScreen extends StatefulWidget {
  const QuizScreen({super.key});
  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  late Course c;
  List<Question> _qs = [];
  bool _init = false, _done = false, _loading = true;
  int _i = 0, _score = 0;
  int? _sel;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_init) return;
    _init = true;
    c = ModalRoute.of(context)!.settings.arguments as Course;
    _load();
  }

  /// Charge le quiz du cours (cache), ou en génère un nouveau (fresh).
  Future<void> _load({bool fresh = false}) async {
    if (fresh) {
      setState(() {
        _loading = true;
        _done = false;
        _i = 0;
        _score = 0;
        _sel = null;
      });
    }
    List<Question> qs;
    try {
      String? json = fresh ? null : Prefs.quizCache(c.id!);
      if (json == null) {
        json = await QuizAi.fetch(c);
        await Prefs.setQuizCache(c.id!, json);
      }
      qs = QuizAi.parse(json);
    } catch (e) {
      qs = Quizzes.forCategory(c.category); // quiz hors-ligne de secours
      if (mounted) snack(context, 'Quiz IA indisponible ($e) : quiz hors-ligne', error: true);
    }
    if (!mounted) return;
    setState(() {
      _qs = qs;
      _loading = false;
    });
  }

  void _answer(int k) => setState(() {
    _sel = k;
    if (k == _qs[_i].answer) _score++;
  });

  Future<void> _next() async {
    if (_i < _qs.length - 1) {
      setState(() {
        _i++;
        _sel = null;
      });
      return;
    }
    setState(() => _done = true);
    try {
      await AppDb.addResult(Prefs.userId, c.id!, _score, _qs.length);
    } catch (e) {
      if (mounted) snack(context, 'Résultat non enregistré : $e', error: true);
    }
  }

  void _retry() => setState(() {
    _i = 0;
    _score = 0;
    _sel = null;
    _done = false;
  });

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text('Quiz · ${c.title}')),
    body: Padding(
      padding: const EdgeInsets.all(20),
      child: _loading
          ? Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const CircularProgressIndicator(),
          const SizedBox(height: 16),
          Text('Génération du quiz sur « ${c.title} »...', textAlign: TextAlign.center),
        ]),
      )
          : _qs.isEmpty
          ? const Center(child: Text('Aucun quiz pour ce cours'))
          : _done
          ? _result()
          : ListView(children: [
        LinearProgressIndicator(value: (_i + 1) / _qs.length, minHeight: 8),
        const SizedBox(height: 8),
        Text('Question ${_i + 1} / ${_qs.length}'),
        const SizedBox(height: 16),
        QuestionView(key: ValueKey(_i), q: _qs[_i], selected: _sel, reveal: true, onPick: _answer),
        if (_sel != null)
          FilledButton(onPressed: _next, child: Text(_i < _qs.length - 1 ? 'Suivant' : 'Voir mon score')),
      ]),
    ),
  );

  Widget _result() => Center(
    child: Column(mainAxisSize: MainAxisSize.min, children: [
      SizedBox(
        width: 120,
        height: 120,
        child: CircularProgressIndicator(value: _score / _qs.length, strokeWidth: 10),
      ),
      const SizedBox(height: 16),
      Text('$_score / ${_qs.length}', style: Theme.of(context).textTheme.displaySmall),
      Text(_score == _qs.length ? 'Parfait ! 🏆' : _score >= _qs.length / 2 ? 'Bien joué 👍' : 'Revois le cours 📚'),
      const SizedBox(height: 20),
      FilledButton(onPressed: _retry, child: const Text('Recommencer')),
      TextButton(onPressed: () => _load(fresh: true), child: const Text('Nouveau quiz sur ce thème')),
      TextButton(onPressed: () => Navigator.pop(context), child: const Text('Retour au cours')),
    ]),
  );
}