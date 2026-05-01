// lib/providers/app_state.dart
// ==============================
// Central ChangeNotifier for all new features:
//  - Daily speaking time tracking
//  - Conversation history (local cache)
//  - Notification preferences
//  - Daily goal
//  - Progress / analytics

import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_models.dart';

class AppState extends ChangeNotifier {

  // ── Daily practice tracking ─────────────────────────────────────────────
  int _todaySeconds = 0;
  int get todaySeconds => _todaySeconds;
  int get todayMinutes => _todaySeconds ~/ 60;

  DailyGoal _dailyGoal = DailyGoal.presets[1]; // 6 min default
  DailyGoal get dailyGoal => _dailyGoal;

  double get dailyProgress =>
      (_todaySeconds / (_dailyGoal.minutes * 60)).clamp(0.0, 1.0);

  // ── Conversation history ────────────────────────────────────────────────
  List<ConversationRecord> _conversations = [];
  List<ConversationRecord> get conversations =>
      List.unmodifiable(_conversations);

  // ── Notification prefs ──────────────────────────────────────────────────
  NotificationPrefs _notifPrefs = const NotificationPrefs();
  NotificationPrefs get notifPrefs => _notifPrefs;

  // ── Progress / analytics ────────────────────────────────────────────────
  double _avgWpm = 0;
  int    _totalFillerWords = 0;
  int    _totalSessions    = 0;
  double get avgWpm          => _avgWpm;
  int    get totalFiller     => _totalFillerWords;
  int    get totalSessions   => _totalSessions;

  // Weekly data (last 7 days, one entry per day)
  List<_DayStat> _weekStats = [];
  List<_DayStat> get weekStats => _weekStats;

  // ── Load all from SharedPreferences ────────────────────────────────────
  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();

    // Daily goal
    final goalJson = prefs.getString('daily_goal');
    if (goalJson != null) {
      _dailyGoal = DailyGoal.fromJson(jsonDecode(goalJson));
    }

    // Today's practice seconds — reset if it's a new day
    final todayKey = _todayKey();
    _todaySeconds = prefs.getInt(todayKey) ?? 0;

    // Notification prefs
    final notifJson = prefs.getString('notif_prefs');
    if (notifJson != null) {
      _notifPrefs = NotificationPrefs.fromJson(jsonDecode(notifJson));
    }

    // Conversations
    final convJson = prefs.getString('conversations');
    if (convJson != null) {
      final list = jsonDecode(convJson) as List;
      _conversations = list
          .map((e) => ConversationRecord.fromJson(e as Map<String, dynamic>))
          .toList()
        ..sort((a, b) => b.date.compareTo(a.date));
    }

    _recalcStats();
    notifyListeners();
  }

  // ── Add speaking time (called from chat screen) ─────────────────────────
  Future<void> addSpeakingSeconds(int seconds) async {
    _todaySeconds += seconds;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_todayKey(), _todaySeconds);
    notifyListeners();
  }

  // ── Save a completed conversation ───────────────────────────────────────
  Future<void> saveConversation(ConversationRecord conv) async {
    _conversations.insert(0, conv);
    if (_conversations.length > 100) _conversations = _conversations.sublist(0, 100);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        'conversations',
        jsonEncode(_conversations.map((c) => c.toJson()).toList()));
    _recalcStats();
    notifyListeners();
  }

  // ── Update daily goal ───────────────────────────────────────────────────
  Future<void> setDailyGoal(DailyGoal goal) async {
    _dailyGoal = goal;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('daily_goal', jsonEncode(goal.toJson()));
    notifyListeners();
  }

  // ── Update notification prefs ───────────────────────────────────────────
  Future<void> setNotifPrefs(NotificationPrefs prefs_) async {
    _notifPrefs = prefs_;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('notif_prefs', jsonEncode(prefs_.toJson()));
    notifyListeners();
  }

  // ── Helpers ─────────────────────────────────────────────────────────────
  String _todayKey() {
    final d = DateTime.now();
    return 'today_seconds_${d.year}_${d.month}_${d.day}';
  }

  void _recalcStats() {
    if (_conversations.isEmpty) {
      _avgWpm = 0; _totalFillerWords = 0; _totalSessions = 0;
      _weekStats = _emptyWeek();
      return;
    }
    _totalSessions    = _conversations.length;
    _totalFillerWords = _conversations.fold(0, (s, c) => s + (c.fillerWords ?? 0));
    final withWpm     = _conversations.where((c) => c.wpm != null).toList();
    _avgWpm           = withWpm.isEmpty ? 0 :
        withWpm.fold(0.0, (s, c) => s + c.wpm!) / withWpm.length;

    // Last 7 days stats
    final now = DateTime.now();
    _weekStats = List.generate(7, (i) {
      final day = DateTime(now.year, now.month, now.day - (6 - i));
      final dayConvs = _conversations.where((c) =>
          c.date.year == day.year &&
          c.date.month == day.month &&
          c.date.day == day.day).toList();
      final mins = dayConvs.fold(0, (s, c) => s + c.durationSeconds) ~/ 60;
      final wpm  = dayConvs.isEmpty ? 0.0 :
          dayConvs.where((c) => c.wpm != null).isEmpty ? 0.0 :
          dayConvs.where((c) => c.wpm != null)
              .fold(0.0, (s, c) => s + c.wpm!) /
          dayConvs.where((c) => c.wpm != null).length;
      return _DayStat(day: day, minutes: mins, wpm: wpm,
          sessions: dayConvs.length);
    });
  }

  List<_DayStat> _emptyWeek() {
    final now = DateTime.now();
    return List.generate(7, (i) {
      final day = DateTime(now.year, now.month, now.day - (6 - i));
      return _DayStat(day: day, minutes: 0, wpm: 0, sessions: 0);
    });
  }
}

class _DayStat {
  final DateTime day;
  final int minutes;
  final double wpm;
  final int sessions;
  const _DayStat({
    required this.day, required this.minutes,
    required this.wpm, required this.sessions,
  });
  String get label => ['M','T','W','T','F','S','S'][day.weekday - 1];
}