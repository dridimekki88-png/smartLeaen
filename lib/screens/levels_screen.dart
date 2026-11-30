import 'package:flutter/material.dart';
import '../data/db.dart';
import '../services/prefs.dart';

/// Infos affichées pour chaque niveau.
class _LevelInfo {
  final String name, subtitle, image;
  final IconData icon;
  final Color color;
  const _LevelInfo(this.name, this.subtitle, this.image, this.icon, this.color);
}

const _levels = [
  _LevelInfo('Débutant', 'Découvre les bases pas à pas', 'assets/levels/debutant.png', Icons.eco, Color(0xFF43A047)),
  _LevelInfo('Intermédiaire', 'Consolide et mets en pratique', 'assets/levels/intermediaire.png', Icons.terrain, Color(0xFFEF6C00)),
  _LevelInfo('Avancé', 'Maîtrise les concepts experts', 'assets/levels/avance.png', Icons.rocket_launch, Color(0xFF5E35B1)),
];

/// Page affichée avant l'accueil : choix du niveau.
class LevelsScreen extends StatefulWidget {
  const LevelsScreen({super.key});
  @override
  State<LevelsScreen> createState() => _LevelsScreenState();
}

class _LevelsScreenState extends State<LevelsScreen> {
  Map<String, int> _counts = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final all = await AppDb.courses();
    final m = <String, int>{};
    for (final c in all) {
      m[c.level] = (m[c.level] ?? 0) + 1;
    }
    if (mounted) setState(() => _counts = m);
  }

  Future<void> _choose(String level) async {
    await Prefs.setLevel(level);
    if (!mounted) return;
    await Navigator.pushNamed(context, '/home', arguments: level);
    _load(); // les cours ont pu être ajoutés / supprimés
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('SmartLearn')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          Text('Choisis ton niveau',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          const Text('La série de cours s\'adapte au niveau sélectionné.'),
          const SizedBox(height: 16),
          for (final l in _levels) _LevelCard(info: l, count: _counts[l.name] ?? 0, onTap: () => _choose(l.name)),
        ]),
      );
}

class _LevelCard extends StatelessWidget {
  final _LevelInfo info;
  final int count;
  final VoidCallback onTap;
  const _LevelCard({required this.info, required this.count, required this.onTap});

  @override
  Widget build(BuildContext context) => Card(
        clipBehavior: Clip.antiAlias,
        margin: const EdgeInsets.only(bottom: 16),
        elevation: 3,
        child: InkWell(
          onTap: onTap,
          child: Stack(children: [
            AspectRatio(
              aspectRatio: 16 / 9,
              child: Image.asset(
                info.image,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                    color: info.color.withOpacity(.25), child: Icon(info.icon, size: 64, color: info.color)),
              ),
            ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.transparent, Colors.black.withOpacity(.75)],
                    stops: const [.45, 1],
                  ),
                ),
              ),
            ),
            Positioned(
              left: 16, right: 16, bottom: 12,
              child: Row(children: [
                CircleAvatar(backgroundColor: info.color, child: Icon(info.icon, color: Colors.white)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(info.name,
                        style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                    Text('${info.subtitle} · $count cours',
                        style: const TextStyle(color: Colors.white70, fontSize: 12)),
                  ]),
                ),
                const Icon(Icons.arrow_forward_ios, color: Colors.white, size: 18),
              ]),
            ),
          ]),
        ),
      );
}
