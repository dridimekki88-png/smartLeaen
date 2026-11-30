import 'package:shared_preferences/shared_preferences.dart';

/// Stockage local (localStorage) : session, thème, niveau, progression, série de jours.
class Prefs {
  static late SharedPreferences _p;
  static Future<void> init() async => _p = await SharedPreferences.getInstance();
  static String? quizCache(int courseId) => _p.getString('quiz_$courseId');
  static Future<void> setQuizCache(int courseId, String json) => _p.setString('quiz_$courseId', json);
  static int get userId => _p.getInt('uid') ?? 0;
  static String? get email => _p.getString('email');
  static String get name => _p.getString('name') ?? '';
  static String get level => _p.getString('level') ?? 'Non évalué';
  static bool get dark => _p.getBool('dark') ?? false;
  static set dark(bool v) => _p.setBool('dark', v);

  static Future<void> login(int id, String name, String email) async {
    await _p.setInt('uid', id);
    await _p.setString('name', name);
    await _p.setString('email', email);
  }

  static Future<void> logout() async {
    for (final k in ['uid', 'name', 'email']) {
      await _p.remove(k);
    }
  }

  static Future<void> setLevel(String l) => _p.setString('level', l);

  // Chapitres vidéo terminés (par utilisateur) et position de reprise (BF09)
  static Set<String> get watched => (_p.getStringList('watched_$userId') ?? []).toSet();
  static Future<void> markWatched(int courseId) =>
      _p.setStringList('watched_$userId', (watched..add('$courseId')).toList());
  static int pos(int courseId) => _p.getInt('pos_$courseId') ?? 0;
  static Future<void> setPos(int courseId, int sec) => _p.setInt('pos_$courseId', sec);

  /// Série de jours d'étude consécutifs (bonus).
  static int touchStreak() {
    final now = DateTime.now();
    String f(DateTime d) => d.toIso8601String().substring(0, 10);
    final today = f(now), last = _p.getString('last');
    int streak = _p.getInt('streak') ?? 0;
    if (last == today) return streak;
    streak = last == f(now.subtract(const Duration(days: 1))) ? streak + 1 : 1;
    _p.setString('last', today);
    _p.setInt('streak', streak);
    return streak;
  }
}
