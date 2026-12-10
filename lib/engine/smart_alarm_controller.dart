class SmartAlarmConfig {
  const SmartAlarmConfig({
    required this.enabled,
    required this.wakeHour,
    required this.wakeMinute,
    required this.rampWindowMinutes,
    this.lastTriggeredDayKey,
  });

  final bool enabled;
  final int wakeHour;
  final int wakeMinute;
  final int rampWindowMinutes;
  final String? lastTriggeredDayKey;

  String get formattedTime {
    final int h = wakeHour % 12 == 0 ? 12 : wakeHour % 12;
    final String m = wakeMinute.toString().padLeft(2, '0');
    final String period = wakeHour >= 12 ? 'PM' : 'AM';
    return '$h:$m $period';
  }

  static String dayKey(DateTime dt) => '${dt.year}-${dt.month}-${dt.day}';

  /// Returns true when [now] falls inside [wakeTime - rampWindowMinutes, wakeTime]
  /// and hasn't already fired today.
  bool shouldTriggerRamp(DateTime now) {
    if (!enabled) return false;
    if (lastTriggeredDayKey == dayKey(now)) return false;

    final wakeTime = DateTime(
      now.year,
      now.month,
      now.day,
      wakeHour,
      wakeMinute,
    );
    final rampStart =
        wakeTime.subtract(Duration(minutes: rampWindowMinutes));

    return !now.isBefore(rampStart) && !now.isAfter(wakeTime);
  }

  SmartAlarmConfig copyWith({
    bool? enabled,
    int? wakeHour,
    int? wakeMinute,
    int? rampWindowMinutes,
    String? lastTriggeredDayKey,
  }) {
    return SmartAlarmConfig(
      enabled: enabled ?? this.enabled,
      wakeHour: wakeHour ?? this.wakeHour,
      wakeMinute: wakeMinute ?? this.wakeMinute,
      rampWindowMinutes: rampWindowMinutes ?? this.rampWindowMinutes,
      lastTriggeredDayKey: lastTriggeredDayKey ?? this.lastTriggeredDayKey,
    );
  }
}
