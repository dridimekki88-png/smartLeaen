import 'package:flutter/material.dart';
import '../data/db.dart';
import '../models.dart';
import '../services/youtube.dart';
import '../widgets/ui.dart';

/// Création / modification d'un cours (CRUD) avec recherche YouTube.
class CourseFormScreen extends StatefulWidget {
  const CourseFormScreen({super.key});
  @override
  State<CourseFormScreen> createState() => _CourseFormScreenState();
}

class _CourseFormScreenState extends State<CourseFormScreen> {
  final _key = GlobalKey<FormState>();
  final _title = TextEditingController(), _desc = TextEditingController(), _video = TextEditingController();
  String _cat = 'Flutter', _level = 'Débutant';
  Course? _edit;
  bool _init = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_init) return;
    _init = true;
    _edit = ModalRoute.of(context)!.settings.arguments as Course?;
    if (_edit != null) {
      _title.text = _edit!.title;
      _desc.text = _edit!.description;
      _video.text = _edit!.videoId;
      _cat = _edit!.category;
      _level = _edit!.level;
    }
  }

  Future<void> _pickVideo() async {
    final id = await showDialog<String>(context: context, builder: (_) => const _YtDialog());
    if (id != null) setState(() => _video.text = id);
  }

  Future<void> _save() async {
    if (!_key.currentState!.validate()) return;
    final c = Course(
      id: _edit?.id, title: _title.text.trim(), description: _desc.text.trim(),
      category: _cat, level: _level, videoId: _video.text.trim(), favorite: _edit?.favorite ?? false,
    );
    try {
      await AppDb.saveCourse(c);
      if (!mounted) return;
      snack(context, _edit == null ? 'Cours créé' : 'Cours modifié');
      Navigator.pop(context);
    } catch (e) {
      if (mounted) snack(context, 'Erreur : $e', error: true);
    }
  }

  String? _required(String? v) => (v == null || v.trim().isEmpty) ? 'Champ obligatoire' : null;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(_edit == null ? 'Nouveau cours' : 'Modifier le cours')),
        body: Form(
          key: _key,
          child: ListView(padding: const EdgeInsets.all(16), children: [
            TextFormField(controller: _title, decoration: const InputDecoration(labelText: 'Titre'), validator: _required),
            const SizedBox(height: 12),
            TextFormField(controller: _desc, maxLines: 3, decoration: const InputDecoration(labelText: 'Description'), validator: _required),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: _cat,
              decoration: const InputDecoration(labelText: 'Catégorie'),
              items: const ['Dart', 'Flutter', 'Web'].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
              onChanged: (v) => setState(() => _cat = v!),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: _level,
              decoration: const InputDecoration(labelText: 'Niveau'),
              items: const ['Débutant', 'Intermédiaire', 'Avancé'].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
              onChanged: (v) => setState(() => _level = v!),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _video,
              decoration: InputDecoration(
                labelText: 'ID de la vidéo YouTube',
                suffixIcon: IconButton(icon: const Icon(Icons.search), onPressed: _pickVideo),
              ),
              validator: _required,
            ),
            const SizedBox(height: 20),
            FilledButton.icon(onPressed: _save, icon: const Icon(Icons.save), label: const Text('Enregistrer')),
          ]),
        ),
      );
}

class _YtDialog extends StatefulWidget {
  const _YtDialog();
  @override
  State<_YtDialog> createState() => _YtDialogState();
}

class _YtDialogState extends State<_YtDialog> {
  List<Map<String, String>> _res = [];
  bool _busy = false;

  Future<void> _go(String q) async {
    setState(() => _busy = true);
    try {
      final r = await YouTube.search(q);
      if (mounted) setState(() => _res = r);
    } catch (e) {
      if (mounted) snack(context, 'YouTube : $e', error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: TextField(
          autofocus: true,
          decoration: const InputDecoration(hintText: 'Rechercher une vidéo', suffixIcon: Icon(Icons.search)),
          onSubmitted: _go,
        ),
        content: SizedBox(
          width: double.maxFinite, height: 320,
          child: _busy
              ? const Center(child: CircularProgressIndicator())
              : ListView(children: [
                  for (final v in _res)
                    ListTile(
                      leading: Image.network(v['thumb']!, width: 64),
                      title: Text(v['title']!, maxLines: 2, overflow: TextOverflow.ellipsis),
                      onTap: () => Navigator.pop(context, v['id']),
                    ),
                ]),
        ),
      );
}
