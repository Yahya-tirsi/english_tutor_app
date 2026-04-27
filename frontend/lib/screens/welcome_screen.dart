// lib/screens/welcome_screen.dart
// ==================================
// Animated welcome screen shown after onboarding completion.
// Displays user name, profile summary, and motivational entry.

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/user_profile.dart';
import '../main.dart';

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _particleController;

  @override
  void initState() {
    super.initState();
    _particleController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();
  }

  @override
  void dispose() {
    _particleController.dispose();
    super.dispose();
  }

  String _levelEmoji(String level) {
    switch (level) {
      case 'beginner':     return '🌱';
      case 'intermediate': return '🚀';
      case 'advanced':     return '⚡';
      default:             return '📚';
    }
  }

  String _levelLabel(String level) {
    return level[0].toUpperCase() + level.substring(1);
  }

  String _goalLabel(String goal) {
    switch (goal) {
      case 'casual':       return 'Casual Chat';
      case 'grammar':      return 'Grammar Focus';
      case 'listening':    return 'Listening';
      case 'professional': return 'Professional';
      default:             return goal;
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final profile = context.watch<UserProfileProvider>().profile;
    final firstName = (user?.displayName ?? 'Learner').split(' ').first;

    return Scaffold(
      backgroundColor: kPrimaryColor,
      body: Stack(
        children: [
          // ── Animated background ──────────────────────────────────────────
          ..._buildBackgroundOrbs(),

          // ── Main content ─────────────────────────────────────────────────
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 60),

                  // Greeting
                  Text(
                    '👋 Hey, $firstName!',
                    style: GoogleFonts.outfit(
                      fontSize: 16,
                      color: kTextSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  )
                      .animate(delay: 200.ms)
                      .fadeIn()
                      .slideY(begin: 0.3, end: 0),

                  const SizedBox(height: 8),

                  // Main title
                  Text(
                    'You\'re all\nset to learn! 🎓',
                    style: GoogleFonts.outfit(
                      fontSize: 40,
                      fontWeight: FontWeight.w800,
                      color: kTextPrimary,
                      height: 1.15,
                      letterSpacing: -1,
                    ),
                  )
                      .animate(delay: 350.ms)
                      .fadeIn()
                      .slideY(begin: 0.3, end: 0),

                  const SizedBox(height: 40),

                  // Profile summary card
                  _buildProfileCard(profile, firstName)
                      .animate(delay: 550.ms)
                      .fadeIn()
                      .slideY(begin: 0.2, end: 0),

                  const SizedBox(height: 32),

                  // Interests chips
                  _buildInterestsSection(profile)
                      .animate(delay: 700.ms)
                      .fadeIn(),

                  const Spacer(),

                  // CTA button
                  _buildStartButton()
                      .animate(delay: 900.ms)
                      .fadeIn()
                      .slideY(begin: 0.3, end: 0),

                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileCard(UserProfile profile, String name) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0F3460), Color(0xFF16213E)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: Colors.white.withOpacity(0.08),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              // Avatar
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [kGoldColor, Color(0xFFFF6B6B)],
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Center(
                  child: Text(
                    name[0].toUpperCase(),
                    style: GoogleFonts.outfit(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: GoogleFonts.outfit(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: kTextPrimary,
                      ),
                    ),
                    Text(
                      'Ready to learn!',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 13,
                        color: kGoldColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),
          const Divider(color: Colors.white12, height: 1),
          const SizedBox(height: 20),

          // Level & Goal row
          Row(
            children: [
              Expanded(
                child: _buildInfoTile(
                  icon: _levelEmoji(profile.level),
                  label: 'Level',
                  value: _levelLabel(profile.level),
                ),
              ),
              Container(
                width: 1,
                height: 44,
                color: Colors.white12,
              ),
              Expanded(
                child: _buildInfoTile(
                  icon: '🎯',
                  label: 'Today\'s Goal',
                  value: _goalLabel(profile.sessionGoal),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInfoTile({
    required String icon,
    required String label,
    required String value,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$icon  $label',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 11,
              color: kTextSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: GoogleFonts.outfit(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: kTextPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInterestsSection(UserProfile profile) {
    if (profile.interests.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Your interests',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 14,
            color: kTextSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: profile.interests.map((interest) {
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: kHighlightColor.withOpacity(0.4),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: Colors.white.withOpacity(0.1),
                ),
              ),
              child: Text(
                interest[0].toUpperCase() + interest.substring(1),
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 13,
                  color: kTextPrimary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildStartButton() {
    return SizedBox(
      width: double.infinity,
      height: 62,
      child: ElevatedButton(
        onPressed: () {
          Navigator.of(context).pushReplacementNamed('/tutors');
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: kGoldColor,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          elevation: 0,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'Choose Your Tutor',
              style: GoogleFonts.outfit(
                fontSize: 17,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.arrow_forward_rounded, size: 20),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildBackgroundOrbs() {
    return [
      Positioned(
        top: -60,
        right: -60,
        child: AnimatedBuilder(
          animation: _particleController,
          builder: (_, __) => Transform.scale(
            scale: 1.0 + 0.1 * _particleController.value,
            child: Container(
              width: 220,
              height: 220,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: kGoldColor.withOpacity(0.07),
              ),
            ),
          ),
        ),
      ),
      Positioned(
        bottom: 100,
        left: -80,
        child: Container(
          width: 280,
          height: 280,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: kHighlightColor.withOpacity(0.1),
          ),
        ),
      ),
    ];
  }
}