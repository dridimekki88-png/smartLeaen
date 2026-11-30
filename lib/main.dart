import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'services/prefs.dart';
import 'widgets/ui.dart';
import 'screens/login_screen.dart';
import 'screens/levels_screen.dart';
import 'screens/home_screen.dart';
import 'screens/course_detail_screen.dart';
import 'screens/course_form_screen.dart';
import 'screens/quiz_screen.dart';
import 'screens/ai_screen.dart';
import 'screens/profile_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: '.env');
  await Prefs.init();
  themeMode.value = Prefs.dark ? ThemeMode.dark : ThemeMode.light;
  runApp(const SmartLearnApp());
}

class SmartLearnApp extends StatelessWidget {
  const SmartLearnApp({super.key});

  ThemeData _theme(Brightness b) => ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF4F46E5), brightness: b),
        appBarTheme: const AppBarTheme(centerTitle: true),
        inputDecorationTheme: InputDecorationTheme(border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))),
        cardTheme: CardThemeData(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
      );

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<ThemeMode>(
        valueListenable: themeMode,
        builder: (_, mode, __) => MaterialApp(
          title: 'SmartLearn',
          debugShowCheckedModeBanner: false,
          theme: _theme(Brightness.light),
          darkTheme: _theme(Brightness.dark),
          themeMode: mode,
          initialRoute: Prefs.email == null ? '/login' : '/levels',
          routes: {
            '/login': (_) => const LoginScreen(),
            '/levels': (_) => const LevelsScreen(),
            '/home': (_) => const HomeScreen(),
            '/detail': (_) => const CourseDetailScreen(),
            '/form': (_) => const CourseFormScreen(),
            '/quiz': (_) => const QuizScreen(),
            '/ai': (_) => const AiScreen(),
            '/profile': (_) => const ProfileScreen(),
          },
        ),
      );
}
