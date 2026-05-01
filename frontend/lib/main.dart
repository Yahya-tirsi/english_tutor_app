// lib/main.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'firebase_options.dart';
import 'services/auth_service.dart';
import 'services/api_service.dart';
import 'models/user_profile.dart';
import 'providers/app_state.dart';

import 'screens/login_screen.dart';
import 'screens/level_screen.dart';
import 'screens/interests_screen.dart';
import 'screens/goal_screen.dart';
import 'screens/welcome_screen.dart';
import 'screens/tutor_selection_screen.dart';
import 'screens/chat_screen.dart';
import 'screens/main_shell.dart';

// ─── Global color tokens ───────────────────────────────────────────────────────
const kPrimaryColor   = Color(0xFF0D0D1A);
const kAccentColor    = Color(0xFF16213E);
const kHighlightColor = Color(0xFF0F3460);
const kGoldColor      = Color(0xFFE94560);
const kTextPrimary    = Color(0xFFF5F5F5);
const kTextSecondary  = Color(0xFFB0BEC5);

// SharedPreferences keys
const kPrefOnboardingDone = 'onboarding_complete';
const kPrefTutorChosen    = 'tutor_chosen';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp, DeviceOrientation.portraitDown,
  ]);
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
  ));

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthService()),
        ChangeNotifierProvider(create: (_) => UserProfileProvider()),
        ChangeNotifierProvider(create: (_) => AppState()),
        Provider(create: (_) => ApiService()),
      ],
      child: const EnglishTutorApp(),
    ),
  );
}

class EnglishTutorApp extends StatelessWidget {
  const EnglishTutorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'English Tutor',
      debugShowCheckedModeBanner: false,
      theme: _theme(),
      home: const AppRouter(),
      routes: {
        '/login':     (_) => const LoginScreen(),
        '/level':     (_) => const LevelScreen(),
        '/interests': (_) => const InterestsScreen(),
        '/goal':      (_) => const GoalScreen(),
        '/welcome':   (_) => const WelcomeScreen(),
        '/tutors':    (_) => const TutorSelectionScreen(),
        '/chat':      (_) => const ChatScreen(),
        '/home':      (_) => const MainShell(),
      },
    );
  }

  ThemeData _theme() => ThemeData(
    useMaterial3: true,
    colorScheme: const ColorScheme.dark(
      primary: kGoldColor, secondary: kHighlightColor,
      surface: kPrimaryColor, onPrimary: Colors.white, onSurface: kTextPrimary,
    ),
    scaffoldBackgroundColor: kPrimaryColor,
    textTheme: GoogleFonts.dmSansTextTheme(ThemeData.dark().textTheme),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: kGoldColor, foregroundColor: Colors.white,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: GoogleFonts.sora(fontWeight: FontWeight.w600, fontSize: 16),
      ),
    ),
  );
}

// ─── Smart Router ──────────────────────────────────────────────────────────────
class AppRouter extends StatefulWidget {
  const AppRouter({super.key});
  @override
  State<AppRouter> createState() => _AppRouterState();
}

class _AppRouterState extends State<AppRouter> {
  @override
  void initState() {
    super.initState();
    _resolve();
  }

  Future<void> _resolve() async {
    await Future.delayed(const Duration(milliseconds: 350));
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) { _go(const LoginScreen()); return; }

    final prefs          = await SharedPreferences.getInstance();
    final onboardingDone = prefs.getBool(kPrefOnboardingDone) ?? false;

    if (!onboardingDone) {
      _go(const LevelScreen());
    } else {
      // Load profile then go to main shell (Practice tab)
      await context.read<UserProfileProvider>().loadFromPrefs();
      _go(const MainShell());
    }
  }

  void _go(Widget screen) {
    if (!mounted) return;
    Navigator.of(context).pushReplacement(PageRouteBuilder(
      pageBuilder: (_, __, ___) => screen,
      transitionsBuilder: (_, anim, __, child) =>
          FadeTransition(opacity: anim, child: child),
      transitionDuration: const Duration(milliseconds: 400),
    ));
  }

  @override
  Widget build(BuildContext context) => const Scaffold(
    backgroundColor: kPrimaryColor,
    body: Center(child: _SplashLogo()),
  );
}

class _SplashLogo extends StatelessWidget {
  const _SplashLogo();
  @override
  Widget build(BuildContext context) => Container(
    width: 90, height: 90,
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [kGoldColor, Color(0xFFFF6B6B)],
        begin: Alignment.topLeft, end: Alignment.bottomRight),
      borderRadius: BorderRadius.circular(26),
      boxShadow: [BoxShadow(
        color: kGoldColor.withOpacity(.4),
        blurRadius: 24, offset: const Offset(0, 8))],
    ),
    child: const Icon(Icons.record_voice_over_rounded,
        size: 46, color: Colors.white),
  );
}