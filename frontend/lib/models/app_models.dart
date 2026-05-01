// lib/models/app_models.dart
// ===========================
// All data models for the app's new features.

import 'dart:convert';

// ─── Conversation / Meeting ────────────────────────────────────────────────
class ConversationRecord {
  final String id;
  final DateTime date;
  final String topic;
  final String tutorId;       // 'emma' | 'john' | 'alex'
  final int durationSeconds;
  final List<String> corrections;
  final List<String> suggestions;
  final String? summary;
  final double? wpm;          // words per minute
  final int? fillerWords;     // count of um/uh/like
  final String level;

  ConversationRecord({
    required this.id,
    required this.date,
    required this.topic,
    required this.tutorId,
    required this.durationSeconds,
    this.corrections = const [],
    this.suggestions = const [],
    this.summary,
    this.wpm,
    this.fillerWords,
    required this.level,
  });

  String get formattedDuration {
    final m = durationSeconds ~/ 60;
    final s = durationSeconds % 60;
    return m > 0 ? '${m}m ${s}s' : '${s}s';
  }

  Map<String, dynamic> toJson() => {
    'id': id, 'date': date.toIso8601String(), 'topic': topic,
    'tutor_id': tutorId, 'duration_seconds': durationSeconds,
    'corrections': corrections, 'suggestions': suggestions,
    'summary': summary, 'wpm': wpm, 'filler_words': fillerWords,
    'level': level,
  };

  factory ConversationRecord.fromJson(Map<String, dynamic> j) =>
      ConversationRecord(
        id:              j['id'] as String,
        date:            DateTime.parse(j['date'] as String),
        topic:           j['topic'] as String,
        tutorId:         j['tutor_id'] as String,
        durationSeconds: j['duration_seconds'] as int,
        corrections:     List<String>.from(j['corrections'] ?? []),
        suggestions:     List<String>.from(j['suggestions'] ?? []),
        summary:         j['summary'] as String?,
        wpm:             (j['wpm'] as num?)?.toDouble(),
        fillerWords:     j['filler_words'] as int?,
        level:           j['level'] as String? ?? 'intermediate',
      );
}


// ─── Progress / Analytics ──────────────────────────────────────────────────
class WeeklyProgress {
  final DateTime weekStart;
  final int totalMinutes;
  final double avgWpm;
  final int totalFillerWords;
  final int sessionsCount;

  const WeeklyProgress({
    required this.weekStart,
    required this.totalMinutes,
    required this.avgWpm,
    required this.totalFillerWords,
    required this.sessionsCount,
  });

  factory WeeklyProgress.fromJson(Map<String, dynamic> j) => WeeklyProgress(
    weekStart:        DateTime.parse(j['week_start']),
    totalMinutes:     j['total_minutes'] as int,
    avgWpm:           (j['avg_wpm'] as num).toDouble(),
    totalFillerWords: j['total_filler_words'] as int,
    sessionsCount:    j['sessions_count'] as int,
  );
}


// ─── Notification Preferences ─────────────────────────────────────────────
class NotificationPrefs {
  final bool enabled;
  final int hour;           // 0-23
  final int minute;         // 0-59
  final List<int> days;     // 1=Mon..7=Sun (ISO weekday)

  const NotificationPrefs({
    this.enabled = false,
    this.hour    = 9,
    this.minute  = 0,
    this.days    = const [1, 2, 3, 4, 5],  // Mon-Fri default
  });

  NotificationPrefs copyWith({
    bool? enabled, int? hour, int? minute, List<int>? days,
  }) => NotificationPrefs(
    enabled: enabled ?? this.enabled,
    hour:    hour    ?? this.hour,
    minute:  minute  ?? this.minute,
    days:    days    ?? this.days,
  );

  Map<String, dynamic> toJson() => {
    'enabled': enabled, 'hour': hour, 'minute': minute, 'days': days,
  };

  factory NotificationPrefs.fromJson(Map<String, dynamic> j) =>
      NotificationPrefs(
        enabled: j['enabled'] as bool? ?? false,
        hour:    j['hour']    as int?  ?? 9,
        minute:  j['minute']  as int?  ?? 0,
        days:    List<int>.from(j['days'] ?? [1,2,3,4,5]),
      );

  String get nextReminderLabel {
    if (!enabled || days.isEmpty) return 'No reminder set';
    final now     = DateTime.now();
    final todayWd = now.weekday;
    // Find soonest day
    for (int offset = 0; offset <= 7; offset++) {
      final wd = ((todayWd - 1 + offset) % 7) + 1;
      if (days.contains(wd)) {
        final candidate = DateTime(
            now.year, now.month, now.day + offset, hour, minute);
        if (candidate.isAfter(now)) {
          final dayName = ['Mon','Tue','Wed','Thu','Fri','Sat','Sun'][wd-1];
          final hh = hour.toString().padLeft(2,'0');
          final mm = minute.toString().padLeft(2,'0');
          return 'Next: $dayName at $hh:$mm';
        }
      }
    }
    return 'No upcoming reminder';
  }
}


// ─── Daily Goal ────────────────────────────────────────────────────────────
class DailyGoal {
  final int minutes;   // 4 | 6 | 8 | 10
  final String label;  // Casual | Strong Start | Committed | Unstoppable

  const DailyGoal({required this.minutes, required this.label});

  static const presets = [
    DailyGoal(minutes: 4,  label: 'Casual'),
    DailyGoal(minutes: 6,  label: 'Strong Start'),
    DailyGoal(minutes: 8,  label: 'Committed'),
    DailyGoal(minutes: 10, label: 'Unstoppable'),
  ];

  static DailyGoal fromMinutes(int m) =>
      presets.firstWhere((g) => g.minutes == m,
          orElse: () => presets[1]);

  Map<String, dynamic> toJson() => {'minutes': minutes, 'label': label};
  factory DailyGoal.fromJson(Map<String, dynamic> j) =>
      DailyGoal(minutes: j['minutes'] as int, label: j['label'] as String);
}