import 'dart:math' as math;

enum WeatherMood {
  clear('Clear', 1.06),
  partlyCloudy('Partly Cloudy', 0.96),
  overcast('Overcast', 0.86),
  rain('Rainy', 0.76),
  storm('Stormy', 0.70);

  const WeatherMood(this.label, this.brightnessFactor);
  final String label;
  final double brightnessFactor;
}

/// Offline solar elevation & daylight curve calculator.
class SolarCalculator {
  const SolarCalculator._();

  /// Returns normalized daylight factor in [0.0, 1.0] for [now].
  /// Uses simplified solar declination & hour-angle geometry when [latitude]
  /// is available, or falls back to local clock solar curve.
  static double daylightFactor(
    DateTime now, {
    double? latitude,
    double? longitude,
  }) {
    final double localHours =
        now.hour + now.minute / 60.0 + now.second / 3600.0;

    if (latitude == null) {
      // Offline solar approximation centered at 12:30 local time
      final double angle = ((localHours - 6.0) / 12.0) * math.pi;
      if (localHours < 6.0 || localHours > 19.0) return 0.0;
      return math.sin(angle.clamp(0.0, math.pi)).clamp(0.0, 1.0);
    }

    final int dayOfYear =
        now.difference(DateTime(now.year, 1, 1)).inDays + 1;
    final double declDeg =
        23.44 * math.sin(2 * math.pi * (dayOfYear - 81) / 365.0);
    final double latRad = latitude * math.pi / 180.0;
    final double declRad = declDeg * math.pi / 180.0;

    // Approximate solar noon offset from timezone & longitude when known
    final double hourAngleDeg = (localHours - 12.0) * 15.0;
    final double hourRad = hourAngleDeg * math.pi / 180.0;

    final double sinElev = math.sin(latRad) * math.sin(declRad) +
        math.cos(latRad) * math.cos(declRad) * math.cos(hourRad);
    return sinElev.clamp(0.0, 1.0);
  }

  /// Maps Open-Meteo WMO weather codes to acoustic [WeatherMood].
  static WeatherMood moodFromWmoCode(int code) {
    if (code <= 1) return WeatherMood.clear;
    if (code == 2) return WeatherMood.partlyCloudy;
    if (code == 3 || code == 45 || code == 48) return WeatherMood.overcast;
    if (code >= 95) return WeatherMood.storm;
    return WeatherMood.rain;
  }
}
