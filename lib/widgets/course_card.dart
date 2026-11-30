import 'package:flutter/material.dart';
import '../models.dart';

class CourseCard extends StatelessWidget {
  final Course course;
  final VoidCallback onTap, onFav;
  final VoidCallback? onEdit, onDelete;
  const CourseCard({super.key, required this.course, required this.onTap, required this.onFav, this.onEdit, this.onDelete});

  @override
  Widget build(BuildContext context) => Card(
        clipBehavior: Clip.antiAlias,
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: InkWell(
          onTap: onTap,
          child: Row(children: [
            Image.network(
              'https://img.youtube.com/vi/${course.videoId}/mqdefault.jpg',
              width: 120, height: 96, fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                  width: 120, height: 96, color: Colors.indigo.shade100,
                  child: const Icon(Icons.play_circle, size: 40)),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(course.title, maxLines: 2, style: const TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text('${course.category} · ${course.level}', style: Theme.of(context).textTheme.bodySmall),
                ]),
              ),
            ),
            Column(children: [
              IconButton(
                icon: Icon(course.favorite ? Icons.favorite : Icons.favorite_border, color: Colors.redAccent),
                onPressed: onFav,
              ),
              if (onEdit != null)
                PopupMenuButton<String>(
                  onSelected: (v) => v == 'edit' ? onEdit!() : onDelete!(),
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'edit', child: Text('Modifier')),
                    PopupMenuItem(value: 'del', child: Text('Supprimer')),
                  ],
                ),
            ]),
          ]),
        ),
      );
}
