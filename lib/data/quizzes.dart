import '../models.dart';

class Quizzes {
  static const bank = <String, List<Question>>{
    'Dart': [
      Question('Quel mot-clé déclare une constante à la compilation ?', ['var', 'final', 'const', 'static'], 2),
      Question('Quel type représente une liste en Dart ?', ['Array', 'List', 'Vector', 'Tuple'], 1),
      Question('Quel mot-clé permet d\'attendre un Future ?', ['await', 'wait', 'yield', 'sync'], 0),
    ],
    'Flutter': [
      Question('Quel widget possède un état modifiable ?', ['StatelessWidget', 'StatefulWidget', 'Text', 'Icon'], 1),
      Question('Quelle méthode reconstruit l\'interface d\'un State ?', ['rebuild()', 'refresh()', 'setState()', 'update()'], 2),
      Question('Quel widget affiche efficacement une longue liste ?', ['Column', 'ListView.builder', 'Stack', 'Row'], 1),
    ],
    'Web': [
      Question('Que signifie HTTP ?', ['HyperText Transfer Protocol', 'High Transfer Text Protocol', 'Hyper Tool Transfer Process', 'Home Text Transfer Protocol'], 0),
      Question('Quel code HTTP signifie « introuvable » ?', ['200', '403', '404', '500'], 2),
      Question('Quel format est le plus utilisé par les API REST ?', ['JSON', 'BMP', 'MP3', 'EXE'], 0),
    ],
  };

  static List<Question> forCategory(String c) => bank[c] ?? [];

  /// Test de positionnement : 2 questions par thème (bonus IA).
  static List<MapEntry<String, Question>> get placement => [
        for (final e in bank.entries)
          for (final q in e.value.take(2)) MapEntry(e.key, q)
      ];
}
