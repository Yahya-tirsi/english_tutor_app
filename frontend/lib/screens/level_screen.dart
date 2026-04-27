// lib/screens/level_screen.dart
// ================================
// Onboarding Step 1: English level selection.
// Uses animated selection cards with progress indicator.

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../models/user_profile.dart';
import '../main.dart';
import '../widgets/onboarding_scaffold.dart';

class LevelScreen extends StatefulWidget {
  const LevelScreen({super.key});

  @override
  State<LevelScreen> createState() => _LevelScreenState();
}

class _LevelScreenState extends State<LevelScreen> {
  String? _selectedLevel;

  final List<_LevelOption> _levels = const [
    _LevelOption(
      id: 'beginner',
      label: 'Beginner',
      sublabel: 'A1 – A2',
      emoji: '🌱',
      description: 'Just starting out. Simple words and sentences.',
      gradient: [Color(0xFF11998E), Color(0xFF38EF7D)],
    ),
    _LevelOption(
      id: 'intermediate',
      label: 'Intermediate',
      sublabel: 'B1 – B2',
      emoji: '🚀',
      description: 'Can hold basic conversations. Working on fluency.',
      gradient: [Color(0xFF4776E6), Color(0xFF8E54E9)],
    ),
    _LevelOption(
      id: 'advanced',
      label: 'Advanced',
      sublabel: 'C1+',
      emoji: '⚡',
      description: 'Confident speaker. Polishing grammar and style.',
      gradient: [Color(0xFFE94560), Color(0xFFF5A623)],
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return OnboardingScaffold(
      step: 1,
      totalSteps: 3,
      title: 'What is your\nEnglish level?',
      subtitle: 'We\'ll adapt your tutor\'s language and difficulty accordingly.',
      canProceed: _selectedLevel != null,
      onNext: () {
        context.read<UserProfileProvider>().setLevel(_selectedLevel!);
        Navigator.of(context).pushReplacementNamed('/interests');
      },
      child: Column(
        children: _levels.asMap().entries.map((e) {
          final index = e.key;
          final level = e.value;
          final isSelected = _selectedLevel == level.id;
          return _LevelCard(
            level: level,
            isSelected: isSelected,
            onTap: () => setState(() => _selectedLevel = level.id),
          )
              .animate(delay: (100 * index).ms)
              .fadeIn()
              .slideX(begin: 0.2, end: 0);
        }).toList(),
      ),
    );
  }
}


class _LevelCard extends StatelessWidget {
  final _LevelOption level;
  final bool isSelected;
  final VoidCallback onTap;

  const _LevelCard({
    required this.level,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: isSelected
              ? LinearGradient(
                  colors: level.gradient,
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                )
              : null,
          color: isSelected ? null : kAccentColor,
          border: Border.all(
            color: isSelected
                ? Colors.transparent
                : Colors.white.withOpacity(0.08),
            width: 1.5,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: level.gradient.first.withOpacity(0.4),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  )
                ]
              : null,
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              // Emoji badge
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(isSelected ? 0.2 : 0.05),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Center(
                  child: Text(level.emoji,
                      style: const TextStyle(fontSize: 26)),
                ),
              ),
              const SizedBox(width: 16),

              // Text content
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          level.label,
                          style: GoogleFonts.outfit(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            level.sublabel,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 11,
                              color: Colors.white.withOpacity(0.9),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      level.description,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 13,
                        color: Colors.white.withOpacity(isSelected ? 0.9 : 0.5),
                      ),
                    ),
                  ],
                ),
              ),

              // Check icon
              AnimatedOpacity(
                opacity: isSelected ? 1.0 : 0.0,
                duration: const Duration(milliseconds: 200),
                child: const Icon(Icons.check_circle_rounded,
                    color: Colors.white, size: 22),
              ),
            ],
          ),
        ),
      ),
    );
  }
}


class _LevelOption {
  final String id;
  final String label;
  final String sublabel;
  final String emoji;
  final String description;
  final List<Color> gradient;

  const _LevelOption({
    required this.id,
    required this.label,
    required this.sublabel,
    required this.emoji,
    required this.description,
    required this.gradient,
  });
}