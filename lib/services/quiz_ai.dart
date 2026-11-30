import 'dart:convert';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import '../models.dart';

/// Génération de quiz avec l'API Gemini (quiz d'un cours + test de positionnement mélangé).
/// Si un modèle est saturé (503) ou sans quota (429/404), l'app essaie automatiquement le suivant.
class QuizAi {
  static List<String>? _models;

  static String get _key {
    final key = (dotenv.env['GEMINI_API_KEY'] ?? '').trim();
    if (key.isEmpty || key == 'votre_cle_gemini') throw Exception('clé GEMINI_API_KEY manquante');
    return key;
  }

  /// Liste des modèles à essayer : GEMINI_MODEL du .env en premier, puis les modèles flash
  /// disponibles pour la clé (les « lite » d'abord : quota plus large).
  static Future<List<String>> models(String key) async {
    if (_models != null) return _models!;
    final forced = (dotenv.env['GEMINI_MODEL'] ?? '').trim();
    final res = await http.get(Uri.https('generativelanguage.googleapis.com', '/v1beta/models', {'key': key, 'pageSize': '200'}));
    if (res.statusCode != 200) {
      if (forced.isNotEmpty) return [forced];
      throw Exception('liste des modèles : erreur ${res.statusCode}');
    }
    final names = [
      for (final m in jsonDecode(res.body)['models'] as List)
        if ((m['supportedGenerationMethods'] as List).contains('generateContent') &&
            (m['name'] as String).contains('flash') &&
            !(m['name'] as String).contains(RegExp(r'image|live|tts|audio|preview|exp|thinking')))
          (m['name'] as String).replaceFirst('models/', '')
    ];
    names.sort((a, b) {
      final la = a.contains('lite') ? 0 : 1, lb = b.contains('lite') ? 0 : 1;
      return la != lb ? la.compareTo(lb) : b.compareTo(a);
    });
    final all = [if (forced.isNotEmpty) forced, ...names.where((n) => n != forced)];
    if (all.isEmpty) throw Exception('aucun modèle disponible pour cette clé');
    return _models = all.take(4).toList();
  }

  static Future<http.Response> _post(String model, String key, String prompt) => http.post(
    Uri.https('generativelanguage.googleapis.com', '/v1beta/models/$model:generateContent', {'key': key}),
    headers: {'Content-Type': 'application/json'},
    body: jsonEncode({
      'contents': [
        {'parts': [{'text': prompt}]}
      ],
      'generationConfig': {'responseMimeType': 'application/json', 'temperature': 0.9},
    }),
  );

  /// Envoie le prompt en essayant plusieurs modèles, et retourne le JSON nettoyé.
  static Future<String> _run(String prompt) async {
    final key = _key;
    int? last;
    for (final model in await models(key)) {
      for (var attempt = 0; attempt < 2; attempt++) {
        final res = await _post(model, key, prompt);
        if (res.statusCode == 200) {
          final text = jsonDecode(res.body)['candidates'][0]['content']['parts'][0]['text'] as String;
          return text.replaceAll('```json', '').replaceAll('```', '').trim();
        }
        last = res.statusCode;
        if ([400, 401, 403].contains(last)) throw Exception('clé Gemini refusée (erreur $last)');
        if (last == 503 && attempt == 0) {
          await Future.delayed(const Duration(seconds: 3)); // un seul nouvel essai si surchargé
          continue;
        }
        break; // 429 / 404 : on passe au modèle suivant
      }
    }
    throw Exception(last == 429 ? 'quota Gemini dépassé, attends 1 minute puis réessaie' : 'erreur $last');
  }

  static bool _valid(Question q) => q.choices.length == 4 && q.answer >= 0 && q.answer <= 3;

  /// Quiz de 10 questions sur le thème d'un cours. Retourne le JSON (mis en cache par l'écran).
  static Future<String> fetch(Course c) async {
    final prompt = 'Tu es un professeur. Crée un quiz de 10 questions à choix multiples, EN FRANÇAIS, '
        'sur le thème de ce cours vidéo.\n'
        'Titre : ${c.title}\nDescription : ${c.description}\nCatégorie : ${c.category}\nNiveau : ${c.level}\n'
        'Chaque question a exactement 4 choix et une seule bonne réponse. Questions variées, sans répétition. '
        'Réponds uniquement par un tableau JSON : [{"q":"...","choices":["a","b","c","d"],"answer":0}] '
        'où answer est l\'index (0 à 3) de la bonne réponse.';
    final json = await _run(prompt);
    parse(json); // valide le format avant de le garder en cache
    return json;
  }

  static List<Question> parse(String json) {
    final qs = [
      for (final m in jsonDecode(json) as List)
        Question(m['q'] as String, List<String>.from(m['choices'] as List), (m['answer'] as num).toInt())
    ];
    if (qs.isEmpty || !qs.every(_valid)) throw Exception('format de quiz invalide');
    return qs;
  }

  /// Test de positionnement : n questions mélangées issues de tous les cours.
  /// Retourne des paires (catégorie du cours, question).
  static Future<List<MapEntry<String, Question>>> mixed(List<Course> courses, {int n = 15}) async {
    if (courses.isEmpty) throw Exception('aucun cours');
    final list = [
      for (var i = 0; i < courses.length; i++)
        '$i. ${courses[i].title} (${courses[i].category}, ${courses[i].level}) : ${courses[i].description}'
    ].join('\n');
    final prompt = 'Tu es un professeur. Crée un test de positionnement de $n questions à choix multiples, EN FRANÇAIS, '
        'qui mélange tous les cours ci-dessous (répartis les questions équitablement entre les cours, dans un ordre mélangé).\n$list\n'
        'Chaque question a exactement 4 choix et une seule bonne réponse. '
        'Réponds uniquement par un tableau JSON : [{"course":0,"q":"...","choices":["a","b","c","d"],"answer":0}] '
        'où course est le numéro du cours et answer l\'index (0 à 3) de la bonne réponse.';
    final json = await _run(prompt);
    final out = [
      for (final m in jsonDecode(json) as List)
        MapEntry(
          courses[(m['course'] as num).toInt() % courses.length].category,
          Question(m['q'] as String, List<String>.from(m['choices'] as List), (m['answer'] as num).toInt()),
        )
    ];
    if (out.isEmpty || !out.every((e) => _valid(e.value))) throw Exception('format de quiz invalide');
    return out;
  }
}