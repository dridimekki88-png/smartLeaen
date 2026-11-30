class Question {
  final String text;
  final List<String> choices;
  final int answer;
  const Question(this.text, this.choices, this.answer);
}

class Course {
  int? id;
  String title, description, category, level, videoId;
  bool favorite;
  Course({this.id, required this.title, required this.description, required this.category,
      required this.level, required this.videoId, this.favorite = false});

  Map<String, Object?> toMap() => {
        'id': id, 'title': title, 'description': description, 'category': category,
        'level': level, 'video_id': videoId, 'favorite': favorite ? 1 : 0,
      };

  factory Course.fromMap(Map<String, Object?> m) => Course(
        id: m['id'] as int?, title: m['title'] as String, description: m['description'] as String,
        category: m['category'] as String, level: m['level'] as String,
        videoId: m['video_id'] as String, favorite: m['favorite'] == 1,
      );
}
