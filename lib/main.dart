import 'package:material_ui/material_ui.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:flutter_localizations/flutter_localizations.dart'
    as flutter_localizations;

import 'firebase_options.dart';
import 'screens/auth_screen.dart';
import 'screens/chat_screen.dart';
import 'services/login_service.dart';

// Theme controller
class AppThemeController extends ChangeNotifier {
  bool _isDarkMode = true;

  bool get isDarkMode => _isDarkMode;

  ThemeMode get themeMode =>
      _isDarkMode ? ThemeMode.dark : ThemeMode.light;

  void toggleTheme() {
    _isDarkMode = !_isDarkMode;
    notifyListeners();
  }
}

// Application entry point
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  debugPrint(
  'CONNECTED FIREBASE PROJECT: ${Firebase.app().options.projectId}',
);

debugPrint(
  'FIREBASE APP NAME: ${Firebase.app().name}',
);
  runApp(const StudentAssistantApp());
}

class StudentAssistantApp extends StatefulWidget {
  const StudentAssistantApp({super.key});

  @override
  State<StudentAssistantApp> createState() =>
      _StudentAssistantAppState();
}

class _StudentAssistantAppState
    extends State<StudentAssistantApp> {

  final AppThemeController themeController =
      AppThemeController();

  final LoginService loginService = LoginService();

  // IMPORTANT: Create the authentication stream only once.
  late final Stream<User?> _authStateChanges;

  @override
  void initState() {
    super.initState();

    _authStateChanges = loginService.authStateChanges;
  }

  @override
  void dispose() {
    themeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {

    final darkColors = ColorScheme.fromSeed(
      seedColor: const Color(0xFF8C7BFF),
      brightness: Brightness.dark,
    );

    final lightColors = ColorScheme.fromSeed(
      seedColor: const Color(0xFF6750A4),
      brightness: Brightness.light,
    );

    final darkTheme = ThemeData(
      useMaterial3: true,
      colorScheme: darkColors,
      scaffoldBackgroundColor: const Color(0xFF10111B),

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: darkColors.surfaceContainerHighest,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide.none,
        ),
      ),
    );

    final lightTheme = ThemeData(
      useMaterial3: true,
      colorScheme: lightColors,
      scaffoldBackgroundColor: const Color(0xFFF7F5FC),

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: lightColors.surfaceContainerHighest,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide.none,
        ),
      ),
    );

    return AnimatedBuilder(
      animation: themeController,

      builder: (context, child) {

        return MaterialApp(
          title: 'AI Student Assistant',
          debugShowCheckedModeBanner: false,

          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            flutter_localizations.GlobalWidgetsLocalizations.delegate,
          ],

          supportedLocales: const [
            Locale('en', 'US'),
          ],

          theme: lightTheme,
          darkTheme: darkTheme,

          themeMode: themeController.themeMode,

          home: StreamBuilder<User?>(
            // Reuse the SAME stream on every theme rebuild.
            stream: _authStateChanges,

            builder: (context, snapshot) {

              if (snapshot.connectionState ==
                  ConnectionState.waiting) {
                return const Scaffold(
                  body: Center(
                    child: CircularProgressIndicator(),
                  ),
                );
              }

              if (snapshot.hasError) {
                return const Scaffold(
                  body: Center(
                    child: Text(
                      'Unable to check authentication status.',
                    ),
                  ),
                );
              }

              if (snapshot.hasData) {
                return ChatScreen(
                  key: const ValueKey('chat_screen'),

                  onSignOut: loginService.signOut,

                  isDarkMode: themeController.isDarkMode,

                  onToggleTheme: themeController.toggleTheme,
                );
              }

              return const AuthScreen();
            },
          ),
        );
      },
    );
  }
}