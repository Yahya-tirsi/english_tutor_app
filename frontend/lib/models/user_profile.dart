// lib/models/user_profile.dart
// ==============================
// Stores the user's learning profile collected during onboarding.
// Persisted to SharedPreferences and provided via ChangeNotifier.

import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class UserProfile {
  final String level;           // 'beginner' | 'intermediate' | 'advanced'
  final List<String> interests; // ['travel', 'business', ...]
  final String sessionGoal;     // 'casual' | 'grammar' | 'listening' | 'professional'
  final String? selectedTutor;  // 'emma' | 'john' | 'alex'
  final String? selectedTopic;  // Topic chosen from Practice tab

  const UserProfile({
    required this.level,
    required this.interests,
    required this.sessionGoal,
    this.selectedTutor,
    this.selectedTopic,
  });

  UserProfile copyWith({
    String? level,
    List<String>? interests,
    String? sessionGoal,
    String? selectedTutor,
    String? selectedTopic,
  }) =>
      UserProfile(
        level:         level         ?? this.level,
        interests:     interests     ?? this.interests,
        sessionGoal:   sessionGoal   ?? this.sessionGoal,
        selectedTutor: selectedTutor ?? this.selectedTutor,
        selectedTopic: selectedTopic ?? this.selectedTopic,
      );

  Map<String, dynamic> toJson() => {
    'level':         level,
    'interests':     interests,
    'session_goal':  sessionGoal,
    'selected_tutor': selectedTutor,
  };

  factory UserProfile.fromJson(Map<String, dynamic> json) => UserProfile(
    level:         json['level'] as String? ?? 'intermediate',
    interests:     List<String>.from(json['interests'] ?? []),
    sessionGoal:   json['session_goal'] as String? ?? 'casual',
    selectedTutor: json['selected_tutor'] as String?,
  );

  factory UserProfile.defaults() => const UserProfile(
    level: 'intermediate',
    interests: [],
    sessionGoal: 'casual',
  );
}


/// ChangeNotifier wrapping UserProfile for Provider integration.
class UserProfileProvider extends ChangeNotifier {
  UserProfile _profile = UserProfile.defaults();
  UserProfile get profile => _profile;

  // Individual getters for convenience
  String get level         => _profile.level;
  List<String> get interests => _profile.interests;
  String get sessionGoal   => _profile.sessionGoal;
  String? get selectedTutor => _profile.selectedTutor;

  void setLevel(String level) {
    _profile = _profile.copyWith(level: level);
    notifyListeners();
  }

  void setInterests(List<String> interests) {
    _profile = _profile.copyWith(interests: interests);
    notifyListeners();
  }

  void setSessionGoal(String goal) {
    _profile = _profile.copyWith(sessionGoal: goal);
    notifyListeners();
  }

  void setSelectedTutor(String tutor) {
    _profile = _profile.copyWith(selectedTutor: tutor);
    notifyListeners();
  }

  void setSelectedTopic(String topic) {
    _profile = _profile.copyWith(selectedTopic: topic);
    notifyListeners();
  }

  /// Persist to local storage.
  /// Always writes onboarding_complete = true.
  /// Call setTutorChosen() separately when tutor is selected.
  Future<void> saveToPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('user_profile', jsonEncode(_profile.toJson()));
    await prefs.setBool('onboarding_complete', true);
  }

  /// Mark that the user has picked a tutor.
  /// After this, the app routes straight to ChatScreen on next launch.
  Future<void> setTutorChosen() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('tutor_chosen', true);
  }

  /// Full reset — used on sign out.
  Future<void> clearAll() async {
    _profile = UserProfile.defaults();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('user_profile');
    await prefs.remove('onboarding_complete');
    await prefs.remove('tutor_chosen');
    notifyListeners();
  }

  /// Load from local storage on app restart
  Future<void> loadFromPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('user_profile');
    if (raw != null) {
      try {
        _profile = UserProfile.fromJson(jsonDecode(raw));
        notifyListeners();
      } catch (_) {
        _profile = UserProfile.defaults();
      }
    }
  }

  /// Clear for logout
  Future<void> clear() async {
    _profile = UserProfile.defaults();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('user_profile');
    await prefs.remove('onboarding_complete');
    notifyListeners();
  }
}