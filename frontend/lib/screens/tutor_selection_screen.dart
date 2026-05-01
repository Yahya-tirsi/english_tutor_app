// lib/screens/tutor_selection_screen.dart
// ==========================================
// Shows the 3 available tutors as beautiful cards.
// User taps a tutor to select and proceed to the chat screen.

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../models/user_profile.dart';
import '../main.dart';
import '../widgets/tutor_card.dart';
import '../models/tutor.dart';

class TutorSelectionScreen extends StatefulWidget {
  const TutorSelectionScreen({super.key});

  @override
  State<TutorSelectionScreen> createState() => _TutorSelectionScreenState();
}

class _TutorSelectionScreenState extends State<TutorSelectionScreen> {
  String? _selectedTutor;

  final List<Tutor> _tutors = const [
    Tutor(
      id: 'emma',
      name: 'Emma',
      tagline: 'Friendly & Encouraging',
      description:
          'Warm and patient, Emma celebrates your progress and corrects mistakes gently. Perfect if you want a safe, supportive space to practice.',
      emoji: '👩‍🏫',
      gradientColors: [Color(0xFFE94560), Color(0xFFFF6B9D)],
      traits: ['Encouraging', 'Patient', 'Warm'],
      voiceNote: 'Soft & clear voice',
    ),
    Tutor(
      id: 'john',
      name: 'John',
      tagline: 'Strict & Precise',
      description:
          'Direct and analytical, John explicitly names grammar rules and pushes you to improve. Great for learners who want structured feedback.',
      emoji: '👨‍💼',
      gradientColors: [Color(0xFF4776E6), Color(0xFF8E54E9)],
      traits: ['Analytical', 'Precise', 'Professional'],
      voiceNote: 'Deep & authoritative',
    ),
    Tutor(
      id: 'alex',
      name: 'Alex',
      tagline: 'Casual & Fun',
      description:
          'Alex chats like a friend — natural, lively, and fun. Corrections are subtle and woven in naturally. Best for building confidence.',
      emoji: '🧑‍🎤',
      gradientColors: [Color(0xFF11998E), Color(0xFF38EF7D)],
      traits: ['Casual', 'Funny', 'Natural'],
      voiceNote: 'Relaxed & friendly',
    ),
  ];

  void _onSelectTutor(String id) {
    setState(() => _selectedTutor = id);
  }

  void _proceed() {
    if (_selectedTutor == null) return;
    context.read<UserProfileProvider>().setSelectedTutor(_selectedTutor!);
    Navigator.of(context).pushNamed('/chat');
  }

  void _goBack() {
    Navigator.of(context).pop(); // This will go back to PracticeTab
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kPrimaryColor,
      body: Stack(
        children: [
          // Background orb
          Positioned(
            top: -100,
            right: -100,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: kGoldColor.withOpacity(0.05),
              ),
            ),
          ),

          SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header with Back Button
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 24, 0),
                  child: Row(
                    children: [
                      // Back arrow button
                      GestureDetector(
                        onTap: _goBack,
                        child: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(30),
                            border: Border.all(
                              color: Colors.white.withOpacity(0.15),
                            ),
                          ),
                          child: const Icon(
                            Icons.arrow_back_ios_rounded,
                            color: kTextPrimary,
                            size: 20,
                          ),
                        ),
                      ).animate().fadeIn(delay: 50.ms).scale(begin: Offset(0.8, 0.8)),
                      const SizedBox(width: 12),
                      // Title text column
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Choose your',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 14,
                                color: kTextSecondary,
                              ),
                            ).animate().fadeIn(delay: 100.ms),
                            Text(
                              'Tutor',
                              style: GoogleFonts.outfit(
                                fontSize: 34,
                                fontWeight: FontWeight.w800,
                                color: kTextPrimary,
                                letterSpacing: -1.5,
                              ),
                            ).animate().fadeIn(delay: 150.ms).slideY(begin: 0.1, end: 0),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 8),

                // Subtitle
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Text(
                    'Each tutor has a unique personality and voice.',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 14,
                      color: kTextSecondary,
                    ),
                  ).animate().fadeIn(delay: 250.ms),
                ),

                const SizedBox(height: 28),

                // Tutor cards
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    itemCount: _tutors.length,
                    itemBuilder: (context, index) {
                      final tutor = _tutors[index];
                      return TutorCard(
                        tutor: tutor,
                        isSelected: _selectedTutor == tutor.id,
                        onTap: () => _onSelectTutor(tutor.id),
                      )
                          .animate(delay: (150 * index + 300).ms)
                          .fadeIn()
                          .slideY(begin: 0.2, end: 0);
                    },
                  ),
                ),

                // Start button
                AnimatedOpacity(
                  opacity: _selectedTutor != null ? 1.0 : 0.4,
                  duration: const Duration(milliseconds: 300),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
                    child: SizedBox(
                      width: double.infinity,
                      height: 62,
                      child: ElevatedButton(
                        onPressed: _selectedTutor != null ? _proceed : null,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Text('🎤  '),
                            Text(
                              'Start Conversation',
                              style: GoogleFonts.outfit(
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}