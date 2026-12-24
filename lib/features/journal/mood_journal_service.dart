import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MoodEntry {
  const MoodEntry({
    required this.id,
    required this.score,
    required this.label,
    required this.note,
    required this.timestamp,
  });

  final String id;
  final int score; // 1..5
  final String label;
  final String note;
  final DateTime timestamp;

  String get dayKey =>
      '${timestamp.year.toString().padLeft(4, '0')}-'
      '${timestamp.month.toString().padLeft(2, '0')}-'
      '${timestamp.day.toString().padLeft(2, '0')}';

  Map<String, dynamic> toJson() => {
        'id': id,
        'score': score,
        'label': label,
        'note': note,
        'timestamp': timestamp.toIso8601String(),
      };

  factory MoodEntry.fromJson(Map<String, dynamic> json) => MoodEntry(
        id: json['id'] as String,
        score: (json['score'] as num).toInt(),
        label: json['label'] as String,
        note: json['note'] as String? ?? '',
        timestamp: DateTime.tryParse(json['timestamp'] as String? ?? '') ??
            DateTime.now(),
      );
}

final moodJournalProvider =
    NotifierProvider<MoodJournalController, List<MoodEntry>>(
  MoodJournalController.new,
);

class MoodJournalController extends Notifier<List<MoodEntry>> {
  static const _kJournalKey = 'aura_v2_mood_journal';

  @override
  List<MoodEntry> build() {
    Future.microtask(_load);
    return const [];
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_kJournalKey);
      if (raw == null || raw.isEmpty) return;
      final list = (jsonDecode(raw) as List<dynamic>)
          .map((e) => MoodEntry.fromJson(e as Map<String, dynamic>))
          .toList()
        ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
      state = list;
    } catch (_) {}
  }

  Future<void> addEntry({
    required int score,
    required String label,
    String note = '',
  }) async {
    final entry = MoodEntry(
      id: 'mood_${DateTime.now().millisecondsSinceEpoch}',
      score: score.clamp(1, 5),
      label: label,
      note: note.trim(),
      timestamp: DateTime.now(),
    );
    final updated = [entry, ...state].take(60).toList();
    state = updated;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _kJournalKey,
        jsonEncode(updated.map((e) => e.toJson()).toList()),
      );
    } catch (_) {}
  }

  int computeStreakDays() {
    if (state.isEmpty) return 0;
    final days = state.map((e) => e.dayKey).toSet();
    var cursor = DateTime.now();
    int streak = 0;
    for (int i = 0; i < 60; i++) {
      final key = '${cursor.year.toString().padLeft(4, '0')}-'
          '${cursor.month.toString().padLeft(2, '0')}-'
          '${cursor.day.toString().padLeft(2, '0')}';
      if (days.contains(key)) {
        streak++;
        cursor = cursor.subtract(const Duration(days: 1));
      } else if (i == 0) {
        cursor = cursor.subtract(const Duration(days: 1));
      } else {
        break;
      }
    }
    return streak;
  }
}
