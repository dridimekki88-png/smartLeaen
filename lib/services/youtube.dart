import 'dart:convert';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;

/// API YouTube Data v3 (search.list) avec cache mémoire pour économiser le quota.
class YouTube {
  static final Map<String, List<Map<String, String>>> _cache = {};

  static Future<List<Map<String, String>>> search(String q) async {
    if (_cache.containsKey(q)) return _cache[q]!;
    final key = dotenv.env['YOUTUBE_API_KEY'] ?? '';
    if (key.isEmpty || key == 'votre_cle_api') throw Exception('clé API manquante (fichier .env)');
    final res = await http.get(Uri.https('www.googleapis.com', '/youtube/v3/search',
        {'part': 'snippet', 'q': q, 'type': 'video', 'maxResults': '10', 'key': key}));
    if (res.statusCode == 403) throw Exception('quota dépassé');
    if (res.statusCode != 200) throw Exception('erreur ${res.statusCode}');
    final items = jsonDecode(res.body)['items'] as List;
    return _cache[q] = [
      for (final i in items)
        {
          'id': i['id']['videoId'] as String,
          'title': i['snippet']['title'] as String,
          'thumb': i['snippet']['thumbnails']['default']['url'] as String,
        }
    ];
  }
}
