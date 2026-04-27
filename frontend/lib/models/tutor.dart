// lib/models/tutor.dart
class Tutor {
  final String id;
  final String name;
  final String tagline;
  final String description;
  final String emoji;
  final List<dynamic> gradientColors;
  final List<String> traits;
  final String voiceNote;

  const Tutor({
    required this.id,
    required this.name,
    required this.tagline,
    required this.description,
    required this.emoji,
    required this.gradientColors,
    required this.traits,
    required this.voiceNote,
  });
}