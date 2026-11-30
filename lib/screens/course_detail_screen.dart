import 'dart:async';
import 'package:flutter/material.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';
import '../data/db.dart';
import '../models.dart';
import '../services/prefs.dart';
import '../widgets/ui.dart';

class CourseDetailScreen extends StatefulWidget {
  const CourseDetailScreen({super.key});
  @override
  State<CourseDetailScreen> createState() => _CourseDetailScreenState();
}

class _CourseDetailScreenState extends State<CourseDetailScreen> {
  late Course c;
  late YoutubePlayerController _ctrl;
  StreamSubscription? _sub;
  bool _watched = false, _init = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_init) return;
    _init = true;
    c = ModalRoute.of(context)!.settings.arguments as Course;
    _watched = Prefs.watched.contains('${c.id}');
    _ctrl = YoutubePlayerController.fromVideoId(
      videoId: c.videoId,
      autoPlay: false,
      startSeconds: Prefs.pos(c.id!).toDouble(),
      params: const YoutubePlayerParams(origin: 'https://www.youtube-nocookie.com'),
    );
    _sub = _ctrl.listen(_onPlayer);
  }

  void _onPlayer(YoutubePlayerValue v) {
    if (mounted && !_watched && v.playerState == PlayerState.ended) {
      Prefs.markWatched(c.id!);
      setState(() => _watched = true);
      snack(context, 'Chapitre terminé : le quiz est débloqué 🎉');
    }
  }

  @override
  void dispose() {
    final id = c.id!;
    _sub?.cancel();
    _ctrl.currentTime.then((t) => Prefs.setPos(id, t.toInt())).whenComplete(_ctrl.close);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(c.title), actions: [
      IconButton(
        icon: Icon(c.favorite ? Icons.favorite : Icons.favorite_border),
        onPressed: () async {
          await AppDb.toggleFav(c);
          setState(() {});
        },
      ),
    ]),
    body: ListView(children: [
      YoutubePlayer(controller: _ctrl, aspectRatio: 16 / 9),
      Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Wrap(spacing: 8, children: [Chip(label: Text(c.category)), Chip(label: Text(c.level))]),
          const SizedBox(height: 12),
          Text(c.description),
          const SizedBox(height: 20),
          FilledButton.icon(
            icon: Icon(_watched ? Icons.quiz : Icons.lock),
            label: Text(_watched ? 'Passer le quiz' : 'Terminez la vidéo pour débloquer le quiz'),
            onPressed: _watched ? () => Navigator.pushNamed(context, '/quiz', arguments: c) : null,
          ),
          if (!_watched)
            TextButton(
              onPressed: () async {
                await Prefs.markWatched(c.id!);
                setState(() => _watched = true);
              },
              child: const Text('Marquer comme terminé'),
            ),
        ]),
      ),
    ]),
  );
}