// lib/screens/interests_screen.dart
// ===================================
// Onboarding Step 2: Multi-select interests screen.
// Grid of tappable topic chips with emoji icons.

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../models/user_profile.dart';
import '../main.dart';
import '../widgets/onboarding_scaffold.dart';

class InterestsScreen extends StatefulWidget {
  const InterestsScreen({super.key});

  @override
  State<InterestsScreen> createState() => _InterestsScreenState();
}

class _InterestsScreenState extends State<InterestsScreen> {
  final Set<String> _selected = {};

  static const _topics = [
    _Topic('travel',        '✈️',  'Travel',           [Color(0xFF2193b0), Color(0xFF6dd5ed)]),
    _Topic('business',      '💼',  'Business',          [Color(0xFF373B44), Color(0xFF4286f4)]),
    _Topic('daily',         '☕',  'Daily Life',        [Color(0xFFDA8A67), Color(0xFFF9D976)]),
    _Topic('technology',    '💻',  'Technology',        [Color(0xFF0F2027), Color(0xFF203A43)]),
    _Topic('education',     '📚',  'Education',         [Color(0xFF11998E), Color(0xFF38EF7D)]),
    _Topic('culture',       '🎬',  'Movies & Culture',  [Color(0xFFB24592), Color(0xFFF15F79)]),
    _Topic('exams',         '📝',  'Exam Prep',         [Color(0xFFF7971E), Color(0xFFFFD200)]),
    _Topic('sports',        '⚽',  'Sports',            [Color(0xFF1D976C), Color(0xFF93F9B9)]),
    _Topic('food',          '🍕',  'Food & Cooking',    [Color(0xFFE53935), Color(0xFFE35D5B)]),
  ];

  @override
  Widget build(BuildContext context) {
    return OnboardingScaffold(
      step: 2,
      totalSteps: 3,
      title: 'What topics\ninterest you?',
      subtitle: 'Pick as many as you like — we\'ll weave them into your conversations.',
      canProceed: _selected.isNotEmpty,
      onNext: () {
        context.read<UserProfileProvider>().setInterests(_selected.toList());
        Navigator.of(context).pushReplacementNamed('/goal');
      },
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 0.9,
        ),
        itemCount: _topics.length,
        itemBuilder: (context, index) {
          final topic = _topics[index];
          final isSelected = _selected.contains(topic.id);
          return _TopicChip(
            topic: topic,
            isSelected: isSelected,
            onTap: () => setState(() {
              if (isSelected) {
                _selected.remove(topic.id);
              } else {
                _selected.add(topic.id);
              }
            }),
          )
              .animate(delay: (50 * index).ms)
              .fadeIn()
              .scale(begin: const Offset(0.8, 0.8));
        },
      ),
    );
  }
}


class _TopicChip extends StatelessWidget {
  final _Topic topic;
  final bool isSelected;
  final VoidCallback onTap;

  const _TopicChip({
    required this.topic,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: isSelected
              ? LinearGradient(
                  colors: topic.gradient,
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                )
              : null,
          color: isSelected ? null : kAccentColor,
          border: Border.all(
            color: isSelected
                ? Colors.transparent
                : Colors.white.withOpacity(0.08),
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: topic.gradient.first.withOpacity(0.35),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  )
                ]
              : null,
        ),
        child: Stack(
          children: [
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(topic.emoji,
                      style: TextStyle(fontSize: isSelected ? 30 : 26)),
                  const SizedBox(height: 8),
                  Text(
                    topic.label,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Colors.white.withOpacity(isSelected ? 1.0 : 0.6),
                    ),
                  ),
                ],
              ),
            ),
            if (isSelected)
              Positioned(
                top: 8,
                right: 8,
                child: Container(
                  width: 18,
                  height: 18,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.3),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.check,
                      size: 12, color: Colors.white),
                ),
              ),
          ],
        ),
      ),
    );
  }
}


class _Topic {
  final String id;
  final String emoji;
  final String label;
  final List<Color> gradient;

  const _Topic(this.id, this.emoji, this.label, this.gradient);
}