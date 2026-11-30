import 'package:flutter/material.dart';
import '../data/db.dart';
import '../services/prefs.dart';
import '../widgets/ui.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  List<Map<String, Object?>> _res = [];
  int _courses = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final r = await AppDb.results(Prefs.userId);
    final n = (await AppDb.courses()).length;
    if (mounted) setState(() {
      _res = r;
      _courses = n;
    });
  }

  @override
  Widget build(BuildContext context) {
    final pct = _courses == 0 ? 0.0 : (Prefs.watched.length / _courses).clamp(0.0, 1.0);
    return Scaffold(
      appBar: AppBar(title: const Text('Profil')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        ListTile(
          leading: CircleAvatar(child: Text(Prefs.name.isEmpty ? '?' : Prefs.name[0].toUpperCase())),
          title: Text(Prefs.name),
          subtitle: Text('${Prefs.email} · Niveau : ${Prefs.level}'),
        ),
        const SizedBox(height: 8),
        Text('Progression globale : ${(pct * 100).round()} %'),
        const SizedBox(height: 6),
        LinearProgressIndicator(value: pct, minHeight: 10),
        SwitchListTile(
          title: const Text('Mode sombre'),
          value: Prefs.dark,
          onChanged: (v) {
            Prefs.dark = v;
            themeMode.value = v ? ThemeMode.dark : ThemeMode.light;
            setState(() {});
          },
        ),
        const Divider(),
        Text('Historique des quiz', style: Theme.of(context).textTheme.titleMedium),
        if (_res.isEmpty) const Padding(padding: EdgeInsets.all(12), child: Text('Aucun quiz passé')),
        for (final r in _res)
          ListTile(
            leading: const Icon(Icons.quiz),
            title: Text('${r['title']}'),
            subtitle: Text('${r['date']}'.substring(0, 10)),
            trailing: Text('${r['score']}/${r['total']}'),
          ),
      ]),
    );
  }
}
