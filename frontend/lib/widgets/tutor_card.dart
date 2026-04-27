// lib/widgets/tutor_card.dart
// ==============================
// Beautiful tutor selection card with gradient header, traits, and selection state.

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/tutor.dart';
import '../main.dart';

class TutorCard extends StatelessWidget {
  final Tutor tutor;
  final bool isSelected;
  final VoidCallback onTap;

  const TutorCard({
    super.key,
    required this.tutor,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = tutor.gradientColors.cast<Color>();

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          color: kAccentColor,
          border: Border.all(
            color: isSelected ? colors.first : Colors.white.withOpacity(0.07),
            width: isSelected ? 2.5 : 1,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: colors.first.withOpacity(0.3),
                    blurRadius: 24,
                    offset: const Offset(0, 8),
                  )
                ]
              : null,
        ),
        child: Column(
          children: [
            // ── Gradient header ────────────────────────────────────────────
            Container(
              height: 100,
              decoration: BoxDecoration(
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(22),
                  topRight: Radius.circular(22),
                ),
                gradient: LinearGradient(
                  colors: colors,
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Stack(
                children: [
                  // Big emoji centered
                  Center(
                    child: Text(tutor.emoji,
                        style: const TextStyle(fontSize: 52)),
                  ),
                  // Selected checkmark
                  if (isSelected)
                    Positioned(
                      top: 14,
                      right: 14,
                      child: Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.25),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.check_rounded,
                            color: Colors.white, size: 18),
                      ),
                    ),
                ],
              ),
            ),

            // ── Card body ──────────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        tutor.name,
                        style: GoogleFonts.outfit(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: kTextPrimary,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          tutor.tagline,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 13,
                            color: colors.first,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 8),

                  Text(
                    tutor.description,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13,
                      color: kTextSecondary,
                      height: 1.6,
                    ),
                  ),

                  const SizedBox(height: 14),

                  // Trait chips + voice badge
                  Row(
                    children: [
                      Expanded(
                        child: Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: tutor.traits.map((trait) {
                            return Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: colors.first.withOpacity(0.12),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: colors.first.withOpacity(0.3),
                                ),
                              ),
                              child: Text(
                                trait,
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 11,
                                  color: colors.first,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.05),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.volume_up_rounded,
                                size: 12, color: kTextSecondary),
                            const SizedBox(width: 4),
                            Text(
                              tutor.voiceNote,
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 10,
                                color: kTextSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}