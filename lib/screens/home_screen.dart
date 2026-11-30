import 'package:flutter/material.dart';
import '../data/db.dart';
import '../models.dart';
import '../services/prefs.dart';
import '../widgets/course_card.dart';
import '../widgets/ui.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Course> _all = [];
  String _q = '';
  int _streak = 0;
  bool _loading = true;
  String? _level; // niveau choisi sur la page précédente (null = tous)
  bool _argsRead = false;

  @override
  void initState() {
    super.initState();
    _streak = Prefs.touchStreak();
    _load();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_argsRead) return;
    _argsRead = true;
    _level = ModalRoute.of(context)?.settings.arguments as String?;
  }

  Future<void> _load() async {
    final l = await AppDb.courses();
    if (!mounted) return;
    setState(() {
      _all = l;
      _loading = false;
    });
  }

  Future<void> _delete(Course c) async {
    if (!await confirm(context, 'Supprimer « ${c.title} » ?')) return;
    await AppDb.deleteCourse(c.id!);
    if (mounted) snack(context, 'Cours supprimé');
    _load();
  }

  Future<void> _logout() async {
    await Prefs.logout();
    if (mounted) Navigator.pushNamedAndRemoveUntil(context, '/login', (r) => false);
  }

  @override
  Widget build(BuildContext context) {
    final q = _q.toLowerCase();
    final shown = _all
        .where((c) => (_level == null || c.level == _level) &&
            (c.title.toLowerCase().contains(q) || c.category.toLowerCase().contains(q)))
        .toList();
    return Scaffold(
      appBar: AppBar(title: Text(_level == null ? 'SmartLearn' : 'Niveau $_level')),
      drawer: Drawer(
        child: ListView(children: [
          UserAccountsDrawerHeader(
            accountName: Text(Prefs.name),
            accountEmail: Text(Prefs.email ?? ''),
            currentAccountPicture: Image.asset('assets/logo.png'),
          ),
          ListTile(leading: const Icon(Icons.home), title: const Text('Accueil'), onTap: () => Navigator.pop(context)),
          ListTile(
              leading: const Icon(Icons.stairs),
              title: const Text('Changer de niveau'),
              onTap: () => Navigator.pushNamedAndRemoveUntil(context, '/levels', (r) => false)),
          ListTile(
              leading: const Icon(Icons.auto_awesome),
              title: const Text('Parcours IA (bonus)'),
              onTap: () => Navigator.popAndPushNamed(context, '/ai')),
          ListTile(
              leading: const Icon(Icons.person),
              title: const Text('Profil et progression'),
              onTap: () => Navigator.popAndPushNamed(context, '/profile')),
          const Divider(),
          ListTile(leading: const Icon(Icons.logout), title: const Text('Déconnexion'), onTap: _logout),
        ]),
      ),
      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.add),
        label: const Text('Cours'),
        onPressed: () async {
          await Navigator.pushNamed(context, '/form');
          _load();
        },
      ),
      body: Column(children: [
        Card(
          margin: const EdgeInsets.fromLTRB(12, 12, 12, 4),
          color: Theme.of(context).colorScheme.primaryContainer,
          child: ListTile(
            leading: const Text('🔥', style: TextStyle(fontSize: 28)),
            title: Text('Série : $_streak jour${_streak > 1 ? 's' : ''} d\'étude'),
            subtitle: Text('Niveau : ${_level ?? Prefs.level}'),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(12),
          child: TextField(
            decoration: const InputDecoration(hintText: 'Rechercher un cours...', prefixIcon: Icon(Icons.search)),
            onChanged: (v) => setState(() => _q = v),
          ),
        ),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : shown.isEmpty
                  ? Center(child: Text(_level == null ? 'Aucun cours trouvé' : 'Aucun cours de niveau $_level'))
                  : ListView.builder(
                      itemCount: shown.length,
                      itemBuilder: (ctx, i) {
                        final c = shown[i];
                        return CourseCard(
                          course: c,
                          onTap: () async {
                            await Navigator.pushNamed(ctx, '/detail', arguments: c);
                            _load();
                          },
                          onFav: () async {
                            await AppDb.toggleFav(c);
                            _load();
                          },
                          onEdit: () async {
                            await Navigator.pushNamed(ctx, '/form', arguments: c);
                            _load();
                          },
                          onDelete: () => _delete(c),
                        );
                      },
                    ),
        ),
      ]),
    );
  }
}
