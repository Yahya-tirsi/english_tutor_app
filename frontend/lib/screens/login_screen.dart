// lib/screens/login_screen.dart
// ================================
// Full auth screen with:
//  - Tab switcher: Sign In / Sign Up
//  - Email + Password fields with validation
//  - Google Sign-In button
//  - Firebase email auth (signInWithEmailAndPassword / createUserWithEmailAndPassword)
//  - Password visibility toggle, validation, error display
//  - Forgot password flow

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../services/auth_service.dart';
import '../main.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  // ── Tab state ──────────────────────────────────────────────────────────────
  late TabController _tabController;
  int _activeTab = 0; // 0 = Sign In, 1 = Sign Up

  // ── Form keys ──────────────────────────────────────────────────────────────
  final _signInFormKey = GlobalKey<FormState>();
  final _signUpFormKey = GlobalKey<FormState>();

  // ── Controllers ────────────────────────────────────────────────────────────
  final _signInEmail    = TextEditingController();
  final _signInPassword = TextEditingController();

  final _signUpName     = TextEditingController();
  final _signUpEmail    = TextEditingController();
  final _signUpPassword = TextEditingController();
  final _signUpConfirm  = TextEditingController();

  // ── Visibility toggles ─────────────────────────────────────────────────────
  bool _signInPassVisible    = false;
  bool _signUpPassVisible    = false;
  bool _signUpConfirmVisible = false;

  // ── UI state ───────────────────────────────────────────────────────────────
  bool    _isLoading    = false;
  String? _errorMessage;

  // ──────────────────────────────────────────────────────────────────────────
  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this)
      ..addListener(() {
        setState(() {
          _activeTab    = _tabController.index;
          _errorMessage = null;
        });
      });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _signInEmail.dispose();    _signInPassword.dispose();
    _signUpName.dispose();     _signUpEmail.dispose();
    _signUpPassword.dispose(); _signUpConfirm.dispose();
    super.dispose();
  }

  // ── Helpers ────────────────────────────────────────────────────────────────
  void _goNext() => Navigator.of(context).pushReplacementNamed('/level');
  void _setError(String m) => setState(() => _errorMessage = m);
  void _clearError()       => setState(() => _errorMessage = null);

  String _fbError(String code) {
    const map = {
      'user-not-found':          'No account found with this email.',
      'wrong-password':          'Incorrect password.',
      'invalid-credential':      'Invalid email or password.',
      'email-already-in-use':    'An account already exists with this email.',
      'weak-password':           'Password must be at least 6 characters.',
      'invalid-email':           'Please enter a valid email address.',
      'network-request-failed':  'No internet connection.',
      'too-many-requests':       'Too many attempts. Please wait.',
      'sign_in_canceled':        'Google sign-in was cancelled.',
    };
    return map[code] ?? 'Authentication failed. Please try again.';
  }

  // ── Actions ────────────────────────────────────────────────────────────────
  Future<void> _signIn() async {
    if (!_signInFormKey.currentState!.validate()) return;
    setState(() { _isLoading = true; _errorMessage = null; });
    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: _signInEmail.text.trim(),
        password: _signInPassword.text,
      );
      if (mounted) _goNext();
    } on FirebaseAuthException catch (e) {
      _setError(_fbError(e.code));
    } catch (_) {
      _setError('Something went wrong. Please try again.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _signUp() async {
    if (!_signUpFormKey.currentState!.validate()) return;
    setState(() { _isLoading = true; _errorMessage = null; });
    try {
      final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: _signUpEmail.text.trim(),
        password: _signUpPassword.text,
      );
      if (_signUpName.text.trim().isNotEmpty) {
        await cred.user?.updateDisplayName(_signUpName.text.trim());
      }
      if (mounted) _goNext();
    } on FirebaseAuthException catch (e) {
      _setError(_fbError(e.code));
    } catch (_) {
      _setError('Something went wrong. Please try again.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _googleSignIn() async {
    setState(() { _isLoading = true; _errorMessage = null; });
    try {
      final cred = await context.read<AuthService>().signInWithGoogle();
      if (cred != null && mounted) _goNext();
    } on FirebaseAuthException catch (e) {
      _setError(_fbError(e.code));
    } catch (_) {
      _setError('Google sign-in failed. Check your internet & Firebase config.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _forgotPassword() async {
    final email = _signInEmail.text.trim();
    if (email.isEmpty) {
      _setError('Enter your email above, then tap Forgot password.');
      return;
    }
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Reset link sent to $email'),
          backgroundColor: const Color(0xFF11998E),
          behavior: SnackBarBehavior.floating,
        ));
      }
    } on FirebaseAuthException catch (e) {
      _setError(_fbError(e.code));
    }
  }

  // ── Validators ─────────────────────────────────────────────────────────────
  String? _vEmail(String? v) {
    if (v == null || v.isEmpty) return 'Enter your email';
    if (!RegExp(r'^[^@]+@[^@]+\.[^@]+').hasMatch(v)) return 'Enter a valid email';
    return null;
  }

  // ── Build ──────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kPrimaryColor,
      body: Stack(
        children: [
          // Background orbs
          Positioned(top: -100, right: -100,
              child: _orb(260, kGoldColor.withOpacity(0.07))),
          Positioned(bottom: -140, left: -80,
              child: _orb(320, kHighlightColor.withOpacity(0.12))),
          Positioned(top: 280, left: -50,
              child: _orb(180, kGoldColor.withOpacity(0.04))),

          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 26),
              child: Column(
                children: [
                  const SizedBox(height: 44),

                  // Logo
                  _buildLogo()
                      .animate()
                      .fadeIn(duration: 500.ms)
                      .scale(begin: const Offset(0.75, 0.75)),

                  const SizedBox(height: 22),

                  Text('English Tutor',
                    style: GoogleFonts.outfit(
                      fontSize: 32, fontWeight: FontWeight.w800,
                      color: kTextPrimary, letterSpacing: -1,
                    ),
                  ).animate(delay: 150.ms).fadeIn().slideY(begin: 0.2, end: 0),

                  const SizedBox(height: 5),

                  Text('Learn with AI voice tutors',
                    style: GoogleFonts.plusJakartaSans(
                        fontSize: 14, color: kTextSecondary),
                  ).animate(delay: 250.ms).fadeIn(),

                  const SizedBox(height: 32),

                  // ── Auth card ────────────────────────────────────────────
                  _buildAuthCard()
                      .animate(delay: 350.ms)
                      .fadeIn()
                      .slideY(begin: 0.12, end: 0),

                  const SizedBox(height: 20),

                  // Divider
                  Row(children: [
                    Expanded(child: Divider(color: Colors.white.withOpacity(0.1))),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      child: Text('or',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 12, color: kTextSecondary.withOpacity(0.5)),
                      ),
                    ),
                    Expanded(child: Divider(color: Colors.white.withOpacity(0.1))),
                  ]).animate(delay: 450.ms).fadeIn(),

                  const SizedBox(height: 20),

                  // Google button
                  _buildGoogleButton()
                      .animate(delay: 500.ms)
                      .fadeIn()
                      .slideY(begin: 0.12, end: 0),

                  const SizedBox(height: 28),

                  Text(
                    'By continuing, you agree to our Terms of Service\nand Privacy Policy.',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 11,
                      color: kTextSecondary.withOpacity(0.45),
                      height: 1.7,
                    ),
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Auth card ──────────────────────────────────────────────────────────────
  Widget _buildAuthCard() {
    return Container(
      decoration: BoxDecoration(
        color: kAccentColor,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withOpacity(0.07)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.25),
            blurRadius: 30,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        children: [
          // Tab selector
          Container(
            margin: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: kPrimaryColor,
              borderRadius: BorderRadius.circular(16),
            ),
            child: TabBar(
              controller: _tabController,
              indicator: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [kGoldColor, Color(0xFFFF6B6B)],
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              indicatorSize: TabBarIndicatorSize.tab,
              dividerColor: Colors.transparent,
              labelStyle: GoogleFonts.outfit(
                  fontWeight: FontWeight.w700, fontSize: 15),
              unselectedLabelStyle: GoogleFonts.outfit(
                  fontWeight: FontWeight.w500, fontSize: 15),
              labelColor: Colors.white,
              unselectedLabelColor: kTextSecondary,
              tabs: const [
                Tab(text: 'Sign In'),
                Tab(text: 'Sign Up'),
              ],
            ),
          ),

          // Error banner
          if (_errorMessage != null)
            _buildErrorBanner(_errorMessage!),

          // Form body
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              transitionBuilder: (child, anim) =>
                  FadeTransition(opacity: anim, child: child),
              child: _activeTab == 0
                  ? _buildSignInForm()
                  : _buildSignUpForm(),
            ),
          ),
        ],
      ),
    );
  }

  // ── Sign In form ───────────────────────────────────────────────────────────
  Widget _buildSignInForm() {
    return Form(
      key: _signInFormKey,
      child: Column(
        key: const ValueKey('signin'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 8),
          _field(
            controller: _signInEmail,
            label: 'Email address',
            hint: 'you@example.com',
            icon: Icons.email_outlined,
            keyboardType: TextInputType.emailAddress,
            validator: _vEmail,
          ),
          const SizedBox(height: 14),
          _field(
            controller: _signInPassword,
            label: 'Password',
            hint: '••••••••',
            icon: Icons.lock_outline_rounded,
            obscure: !_signInPassVisible,
            suffix: _eyeIcon(_signInPassVisible,
                () => setState(() => _signInPassVisible = !_signInPassVisible)),
            validator: (v) =>
                (v == null || v.isEmpty) ? 'Enter your password' : null,
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: _forgotPassword,
              style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap),
              child: Text('Forgot password?',
                style: GoogleFonts.plusJakartaSans(
                    fontSize: 13, color: kGoldColor,
                    fontWeight: FontWeight.w600),
              ),
            ),
          ),
          const SizedBox(height: 18),
          _cta('Sign In', _signIn),
        ],
      ),
    );
  }

  // ── Sign Up form ───────────────────────────────────────────────────────────
  Widget _buildSignUpForm() {
    return Form(
      key: _signUpFormKey,
      child: Column(
        key: const ValueKey('signup'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 8),
          _field(
            controller: _signUpName,
            label: 'Full name',
            hint: 'Jane Doe',
            icon: Icons.person_outline_rounded,
            validator: (v) =>
                (v == null || v.trim().isEmpty) ? 'Enter your name' : null,
          ),
          const SizedBox(height: 14),
          _field(
            controller: _signUpEmail,
            label: 'Email address',
            hint: 'you@example.com',
            icon: Icons.email_outlined,
            keyboardType: TextInputType.emailAddress,
            validator: _vEmail,
          ),
          const SizedBox(height: 14),
          _field(
            controller: _signUpPassword,
            label: 'Password',
            hint: 'At least 6 characters',
            icon: Icons.lock_outline_rounded,
            obscure: !_signUpPassVisible,
            suffix: _eyeIcon(_signUpPassVisible,
                () => setState(() => _signUpPassVisible = !_signUpPassVisible)),
            validator: (v) {
              if (v == null || v.isEmpty) return 'Enter a password';
              if (v.length < 6) return 'Minimum 6 characters';
              return null;
            },
          ),
          const SizedBox(height: 14),
          _field(
            controller: _signUpConfirm,
            label: 'Confirm password',
            hint: '••••••••',
            icon: Icons.lock_outline_rounded,
            obscure: !_signUpConfirmVisible,
            suffix: _eyeIcon(_signUpConfirmVisible,
                () => setState(
                    () => _signUpConfirmVisible = !_signUpConfirmVisible)),
            validator: (v) {
              if (v == null || v.isEmpty) return 'Confirm your password';
              if (v != _signUpPassword.text) return 'Passwords do not match';
              return null;
            },
          ),
          const SizedBox(height: 22),
          _cta('Create Account', _signUp),
        ],
      ),
    );
  }

  // ── Shared field widget ────────────────────────────────────────────────────
  Widget _field({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    bool obscure = false,
    Widget? suffix,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
          style: GoogleFonts.plusJakartaSans(
              fontSize: 12, fontWeight: FontWeight.w600,
              color: kTextSecondary)),
        const SizedBox(height: 7),
        TextFormField(
          controller: controller,
          obscureText: obscure,
          keyboardType: keyboardType,
          onChanged: (_) => _clearError(),
          validator: validator,
          style: GoogleFonts.plusJakartaSans(
              color: kTextPrimary, fontSize: 15),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: GoogleFonts.plusJakartaSans(
                color: kTextSecondary.withOpacity(0.3), fontSize: 14),
            prefixIcon: Icon(icon, color: kTextSecondary, size: 19),
            suffixIcon: suffix,
            filled: true,
            fillColor: kPrimaryColor,
            contentPadding: const EdgeInsets.symmetric(
                horizontal: 16, vertical: 15),
            border: _border(Colors.white.withOpacity(0.08)),
            enabledBorder: _border(Colors.white.withOpacity(0.08)),
            focusedBorder: _border(kGoldColor, width: 1.5),
            errorBorder: _border(Colors.redAccent.withOpacity(0.6)),
            focusedErrorBorder: _border(Colors.redAccent),
            errorStyle: GoogleFonts.plusJakartaSans(
                fontSize: 11, color: Colors.redAccent),
          ),
        ),
      ],
    );
  }

  OutlineInputBorder _border(Color c, {double width = 1}) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: BorderSide(color: c, width: width),
      );

  Widget _eyeIcon(bool visible, VoidCallback onTap) => IconButton(
    icon: Icon(
      visible ? Icons.visibility_off_outlined : Icons.visibility_outlined,
      color: kTextSecondary, size: 19,
    ),
    onPressed: onTap,
  );

  // ── Primary CTA ────────────────────────────────────────────────────────────
  Widget _cta(String label, VoidCallback onPressed) => SizedBox(
    height: 54,
    child: ElevatedButton(
      onPressed: _isLoading ? null : onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: kGoldColor,
        disabledBackgroundColor: kGoldColor.withOpacity(0.45),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        elevation: 0,
      ),
      child: _isLoading
          ? const SizedBox(width: 22, height: 22,
              child: CircularProgressIndicator(
                  strokeWidth: 2.5, color: Colors.white))
          : Text(label,
              style: GoogleFonts.outfit(
                  fontSize: 16, fontWeight: FontWeight.w700,
                  color: Colors.white)),
    ),
  );

  // ── Google button ──────────────────────────────────────────────────────────
  Widget _buildGoogleButton() => SizedBox(
    width: double.infinity,
    height: 54,
    child: ElevatedButton(
      onPressed: _isLoading ? null : _googleSignIn,
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.white,
        disabledBackgroundColor: Colors.white70,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        elevation: 0,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(width: 22, height: 22,
              child: CustomPaint(painter: _GoogleLogoPainter())),
          const SizedBox(width: 12),
          Text('Continue with Google',
            style: GoogleFonts.outfit(
              fontSize: 15, fontWeight: FontWeight.w700,
              color: const Color(0xFF1A1A2E),
            ),
          ),
        ],
      ),
    ),
  );

  // ── Error banner ───────────────────────────────────────────────────────────
  Widget _buildErrorBanner(String msg) => Container(
    margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
    decoration: BoxDecoration(
      color: Colors.red.withOpacity(0.12),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: Colors.redAccent.withOpacity(0.35)),
    ),
    child: Row(children: [
      const Icon(Icons.error_outline_rounded,
          color: Colors.redAccent, size: 17),
      const SizedBox(width: 8),
      Expanded(child: Text(msg,
        style: GoogleFonts.plusJakartaSans(
            fontSize: 13, color: Colors.redAccent))),
      GestureDetector(
        onTap: _clearError,
        child: const Icon(Icons.close_rounded,
            color: Colors.redAccent, size: 16)),
    ]),
  ).animate().fadeIn(duration: 200.ms).shakeX(hz: 4, amount: 4);

  // ── Logo ───────────────────────────────────────────────────────────────────
  Widget _buildLogo() => Container(
    width: 84, height: 84,
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [kGoldColor, Color(0xFFFF6B6B)],
        begin: Alignment.topLeft, end: Alignment.bottomRight,
      ),
      borderRadius: BorderRadius.circular(24),
      boxShadow: [BoxShadow(
        color: kGoldColor.withOpacity(0.45),
        blurRadius: 26, offset: const Offset(0, 10),
      )],
    ),
    child: const Icon(Icons.record_voice_over_rounded,
        size: 44, color: Colors.white),
  );

  Widget _orb(double size, Color color) => Container(
    width: size, height: size,
    decoration: BoxDecoration(shape: BoxShape.circle, color: color),
  );
}


// ── Google "G" logo ────────────────────────────────────────────────────────
class _GoogleLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2;
    final colors = [
      const Color(0xFF4285F4),
      const Color(0xFF34A853),
      const Color(0xFFFBBC05),
      const Color(0xFFEA4335),
    ];
    for (int i = 0; i < 4; i++) {
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: r),
        (i * 90 - 45) * 3.14159 / 180,
        90 * 3.14159 / 180,
        true,
        Paint()..color = colors[i],
      );
    }
    // White inner circle + blue bar
    canvas.drawCircle(c, r * 0.55, Paint()..color = Colors.white);
    canvas.drawRect(
      Rect.fromLTWH(c.dx, c.dy - r * 0.18, r * 0.95, r * 0.36),
      Paint()..color = const Color(0xFF4285F4),
    );
  }

  @override
  bool shouldRepaint(_) => false;
}