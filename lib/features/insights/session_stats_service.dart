import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../engine/sound_mode.dart';

/// Tracks listening minutes per [AuraMode] across recent days locally.
class SessionStatsService {
  static const _kStatsKey = 'aura_listening_stats_v1';

  Future<Map<AuraMode, int>> loadWeeklyMinutes() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_kStatsKey);
      if (raw == null || raw.isEmpty) {
        return {for (final m in AuraMode.values) m: 0};
      }
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final now = DateTime.now();
      final totalsSeconds = <AuraMode, int>{
        for (final m in AuraMode.values) m: 0,
      };

      for (int offset = 0; offset < 7; offset++) {
        final day = now.subtract(Duration(days: offset));
        final key = _dayKey(day);
        final dayMap = decoded[key] as Map<String, dynamic>?;
        if (dayMap == null) continue;
        for (final mode in AuraMode.values) {
          totalsSeconds[mode] =
              (totalsSeconds[mode] ?? 0) + ((dayMap[mode.name] as num?)?.toInt() ?? 0);
        }
      }

      return {
        for (final m in AuraMode.values) m: (totalsSeconds[m]! / 60).round(),
      };
    } catch (_) {
      return {for (final m in AuraMode.values) m: 0};
    }
  }

  Future<void> recordSeconds(AuraMode mode, int seconds) async {
    if (seconds <= 0) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_kStatsKey);
      final Map<String, dynamic> decoded = raw == null || raw.isEmpty
          ? <String, dynamic>{}
          : Map<String, dynamic>.from(jsonDecode(raw) as Map);

      final todayKey = _dayKey(DateTime.now());
      final dayMap = Map<String, dynamic>.from(
        (decoded[todayKey] as Map?) ?? <String, dynamic>{},
      );
      dayMap[mode.name] = ((dayMap[mode.name] as num?)?.toInt() ?? 0) + seconds;
      decoded[todayKey] = dayMap;

      // Prune entries older than 14 days
      final cutoff = DateTime.now().subtract(const Duration(days: 14));
      decoded.removeWhere((k, _) {
        final dt = DateTime.tryParse(k);
        return dt != null && dt.isBefore(cutoff);
      });

      await prefs.setString(_kStatsKey, jsonEncode(decoded));
    } catch (_) {}
  }

  static String _dayKey(DateTime dt) =>
      '${dt.year.toString().padLeft(4, '0')}-'
      '${dt.month.toString().padLeft(2, '0')}-'
      '${dt.day.toString().padLeft(2, '0')}';
}
