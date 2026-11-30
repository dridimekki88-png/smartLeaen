import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import '../models.dart';

/// Base de données locale SQLite : users, courses, results (CRUD complet sur courses).
class AppDb {
  static Database? _db;
  static Future<Database> get db async => _db ??= await _open();

  // Les videoId sont provisoires : à remplacer via le formulaire (recherche YouTube).
  static final _seed = [
    Course(title: 'Introduction à Dart', description: 'Variables, fonctions, listes et programmation asynchrone.', category: 'Dart', level: 'Débutant', videoId: 'lHhRhPV--G0'),
    Course(title: 'Flutter : les widgets', description: 'Stateless, Stateful, layouts et navigation.', category: 'Flutter', level: 'Débutant', videoId: 'lHhRhPV--G0'),
    Course(title: 'Flutter avancé', description: 'Gestion d\'état, architecture et performances.', category: 'Flutter', level: 'Avancé', videoId: 'lHhRhPV--G0'),
    Course(title: 'API REST et HTTP', description: 'Requêtes, codes de statut et JSON.', category: 'Web', level: 'Intermédiaire', videoId: 'lHhRhPV--G0'),
  ];

  static Future<Database> _open() async {
    final path = join(await getDatabasesPath(), 'smartlearn.db');
    return openDatabase(path, version: 1, onCreate: (d, v) async {
      await d.execute('CREATE TABLE users(id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT, email TEXT UNIQUE, password TEXT)');
      await d.execute('CREATE TABLE courses(id INTEGER PRIMARY KEY AUTOINCREMENT, title TEXT, description TEXT, category TEXT, level TEXT, video_id TEXT, favorite INTEGER DEFAULT 0)');
      await d.execute('CREATE TABLE results(id INTEGER PRIMARY KEY AUTOINCREMENT, user_id INTEGER, course_id INTEGER, score INTEGER, total INTEGER, date TEXT)');
      for (final c in _seed) {
        await d.insert('courses', c.toMap()..remove('id'));
      }
    });
  }

  static String _hash(String s) => sha256.convert(utf8.encode(s)).toString();

  // --- Authentification ---
  static Future<int> register(String name, String email, String pw) async =>
      (await db).insert('users', {'name': name, 'email': email.toLowerCase(), 'password': _hash(pw)});

  static Future<Map<String, Object?>?> login(String email, String pw) async {
    final r = await (await db).query('users', where: 'email=? AND password=?', whereArgs: [email.toLowerCase(), _hash(pw)]);
    return r.isEmpty ? null : r.first;
  }

  // --- CRUD cours ---
  static Future<List<Course>> courses() async =>
      [for (final m in await (await db).query('courses', orderBy: 'id DESC')) Course.fromMap(m)];

  static Future<void> saveCourse(Course c) async {
    final d = await db;
    if (c.id == null) {
      await d.insert('courses', c.toMap()..remove('id'));
    } else {
      await d.update('courses', c.toMap(), where: 'id=?', whereArgs: [c.id]);
    }
  }

  static Future<void> deleteCourse(int id) async => (await db).delete('courses', where: 'id=?', whereArgs: [id]);

  static Future<void> toggleFav(Course c) async {
    c.favorite = !c.favorite;
    await saveCourse(c);
  }

  // --- Résultats des quiz ---
  static Future<void> addResult(int uid, int cid, int score, int total) async => (await db).insert(
      'results', {'user_id': uid, 'course_id': cid, 'score': score, 'total': total, 'date': DateTime.now().toIso8601String()});

  static Future<List<Map<String, Object?>>> results(int uid) async => (await db).rawQuery(
      'SELECT r.score, r.total, r.date, c.title FROM results r JOIN courses c ON c.id=r.course_id WHERE r.user_id=? ORDER BY r.id DESC', [uid]);
}
