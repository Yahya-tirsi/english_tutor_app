// lib/main.dart
// ==============
// App entry point with smart routing:
//
//  NOT logged in         → LoginScreen
//  Logged in, no profile → Onboarding (level → interests → goal → welcome)
//  Logged in, has profile, no tutor → TutorSelectionScreen
//  Logged in, has profile + tutor   → ChatScreen  ← skips everything
//
// Onboarding runs ONCE. After that every launch goes straight to the app.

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
import 'screens/login_screen.dart';
import 'screens/level_screen.dart';
import 'screens/interests_screen.dart';
import 'screens/goal_screen.dart';
import 'screens/welcome_screen.dart';
import 'screens/tutor_selection_screen.dart';
import 'screens/chat_screen.dart';

// ─── Global color tokens ───────────────────────────────────────────────────────
const kPrimaryColor   = Color(0xFF1A1A2E);
const kAccentColor    = Color(0xFF16213E);
const kHighlightColor = Color(0xFF0F3460);
const kGoldColor      = Color(0xFFE94560);
const kSurfaceColor   = Color(0xFF16213E);
const kTextPrimary    = Color(0xFFF5F5F5);
const kTextSecondary  = Color(0xFFB0BEC5);

// ─── SharedPreferences keys ────────────────────────────────────────────────────
const kPrefOnboardingDone = 'onboarding_complete';  // bool
const kPrefTutorChosen    = 'tutor_chosen';          // bool

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
  ));

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthService()),
        ChangeNotifierProvider(create: (_) => UserProfileProvider()),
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
      },
    );
  }

  ThemeData _theme() => ThemeData(
    useMaterial3: true,
    colorScheme: const ColorScheme.dark(
      primary:   kGoldColor,
      secondary: kHighlightColor,
      surface:   kPrimaryColor,
      onPrimary: Colors.white,
      onSurface: kTextPrimary,
    ),
    scaffoldBackgroundColor: kPrimaryColor,
    textTheme: GoogleFonts.plusJakartaSansTextTheme(ThemeData.dark().textTheme)
        .copyWith(
          displayLarge: GoogleFonts.outfit(
              color: kTextPrimary, fontWeight: FontWeight.w700),
          titleLarge: GoogleFonts.outfit(
              color: kTextPrimary, fontWeight: FontWeight.w600),
        ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: kGoldColor,
        foregroundColor: Colors.white,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: GoogleFonts.outfit(fontWeight: FontWeight.w600, fontSize: 16),
      ),
    ),
  );
}


// ─── Smart Router ──────────────────────────────────────────────────────────────
//
//  Runs once on startup, checks Firebase + SharedPreferences, then
//  replaces itself with the correct screen. Never shows onboarding twice.
//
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
    // Small delay so the splash/loader is visible for at least one frame
    await Future.delayed(const Duration(milliseconds: 300));

    final user = FirebaseAuth.instance.currentUser;

    // ── Not logged in → show login ─────────────────────────────────────────
    if (user == null) {
      _go(const LoginScreen());
      return;
    }

    final prefs          = await SharedPreferences.getInstance();
    final onboardingDone = prefs.getBool(kPrefOnboardingDone) ?? false;
    final tutorChosen    = prefs.getBool(kPrefTutorChosen)    ?? false;

    // ── Load saved profile into provider ──────────────────────────────────
    if (onboardingDone) {
      await context.read<UserProfileProvider>().loadFromPrefs();
    }

    // ── Route decision ────────────────────────────────────────────────────
    if (!onboardingDone) {
      // First time after login → onboarding
      _go(const LevelScreen());
    } else if (!tutorChosen) {
      // Completed onboarding but never picked a tutor
      _go(const TutorSelectionScreen());
    } else {
      // Fully set up → straight to chat
      _go(const ChatScreen());
    }
  }

  void _go(Widget screen) {
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => screen,
        transitionsBuilder: (_, anim, __, child) =>
            FadeTransition(opacity: anim, child: child),
        transitionDuration: const Duration(milliseconds: 400),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Splash / loading screen while we decide
    return const Scaffold(
      backgroundColor: kPrimaryColor,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Logo
            _SplashLogo(),
            SizedBox(height: 32),
            SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(
                color: kGoldColor,
                strokeWidth: 2.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SplashLogo extends StatelessWidget {
  const _SplashLogo();
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 90,
      height: 90,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [kGoldColor, Color(0xFFFF6B6B)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(26),
        boxShadow: [
          BoxShadow(
            color: kGoldColor.withOpacity(0.4),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: const Icon(
        Icons.record_voice_over_rounded,
        size: 46,
        color: Colors.white,
      ),
    );
  }
}