// lib/screens/goal_screen.dart
// ==============================
// Onboarding Step 3: Session goal selection.

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../models/user_profile.dart';
import '../main.dart';
import '../widgets/onboarding_scaffold.dart';

class GoalScreen extends StatefulWidget {
  const GoalScreen({super.key});

  @override
  State<GoalScreen> createState() => _GoalScreenState();
}

class _GoalScreenState extends State<GoalScreen> {
  String? _selectedGoal;

  static const _goals = [
    _Goal('casual',       '💬', 'Casual Conversation',
        'Just chat naturally and build fluency', kGoldColor),
    _Goal('grammar',      '📐', 'Grammar Practice',
        'Focus on correcting mistakes & rules', Color(0xFF4776E6)),
    _Goal('listening',    '👂', 'Listening Practice',
        'Train your ear for natural speech', Color(0xFF11998E)),
    _Goal('professional', '👔', 'Professional English',
        'Business language & formal register', Color(0xFFB24592)),
  ];

  static const kGoldColor = Color(0xFFE94560);

  @override
  Widget build(BuildContext context) {
    return OnboardingScaffold(
      step: 3,
      totalSteps: 3,
      title: 'What\'s your\nlearning focus?',
      subtitle: 'This helps your tutor know what to emphasize today.',
      canProceed: _selectedGoal != null,
      nextLabel: 'Let\'s Go! 🎉',
      onNext: () async {
        final profile = context.read<UserProfileProvider>();
        profile.setSessionGoal(_selectedGoal!);
        await profile.saveToPrefs();
        if (mounted) {
          Navigator.of(context).pushReplacementNamed('/welcome');
        }
      },
      child: Column(
        children: _goals.asMap().entries.map((e) {
          final index = e.key;
          final goal = e.value;
          final isSelected = _selectedGoal == goal.id;

          return GestureDetector(
            onTap: () => setState(() => _selectedGoal = goal.id),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              margin: const EdgeInsets.only(bottom: 14),
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                color: isSelected
                    ? goal.color.withOpacity(0.15)
                    : const Color(0xFF16213E),
                border: Border.all(
                  color: isSelected
                      ? goal.color
                      : Colors.white.withOpacity(0.08),
                  width: isSelected ? 2 : 1,
                ),
                boxShadow: isSelected
                    ? [
                        BoxShadow(
                          color: goal.color.withOpacity(0.2),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        )
                      ]
                    : null,
              ),
              child: Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: goal.color.withOpacity(isSelected ? 0.2 : 0.08),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Center(
                      child: Text(goal.emoji,
                          style: const TextStyle(fontSize: 24)),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          goal.label,
                          style: GoogleFonts.outfit(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          goal.description,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 13,
                            color: Colors.white.withOpacity(0.5),
                          ),
                        ),
                      ],
                    ),
                  ),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isSelected ? goal.color : Colors.transparent,
                      border: Border.all(
                        color: isSelected
                            ? goal.color
                            : Colors.white.withOpacity(0.2),
                        width: 2,
                      ),
                    ),
                    child: isSelected
                        ? const Icon(Icons.check,
                            size: 14, color: Colors.white)
                        : null,
                  ),
                ],
              ),
            )
                .animate(delay: (100 * index).ms)
                .fadeIn()
                .slideX(begin: 0.15, end: 0),
          );
        }).toList(),
      ),
    );
  }
}

class _Goal {
  final String id;
  final String emoji;
  final String label;
  final String description;
  final Color color;

  const _Goal(this.id, this.emoji, this.label, this.description, this.color);
}