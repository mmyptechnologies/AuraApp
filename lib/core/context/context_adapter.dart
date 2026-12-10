import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:http/http.dart' as http;
import 'package:sensors_plus/sensors_plus.dart';

import '../circadian/solar_calculator.dart';

class ContextSnapshot {
  const ContextSnapshot({
    required this.weatherMood,
    required this.daylightFactor,
    required this.cadenceTrackingEnabled,
    required this.weatherSyncEnabled,
    this.detectedCadenceBpm,
    this.temperatureCelsius,
  });

  final WeatherMood weatherMood;
  final double daylightFactor;
  final bool cadenceTrackingEnabled;
  final bool weatherSyncEnabled;
  final double? detectedCadenceBpm;
  final double? temperatureCelsius;

  ContextSnapshot copyWith({
    WeatherMood? weatherMood,
    double? daylightFactor,
    bool? cadenceTrackingEnabled,
    bool? weatherSyncEnabled,
    double? detectedCadenceBpm,
    bool clearCadence = false,
    double? temperatureCelsius,
  }) {
    return ContextSnapshot(
      weatherMood: weatherMood ?? this.weatherMood,
      daylightFactor: daylightFactor ?? this.daylightFactor,
      cadenceTrackingEnabled:
          cadenceTrackingEnabled ?? this.cadenceTrackingEnabled,
      weatherSyncEnabled: weatherSyncEnabled ?? this.weatherSyncEnabled,
      detectedCadenceBpm:
          clearCadence ? null : (detectedCadenceBpm ?? this.detectedCadenceBpm),
      temperatureCelsius: temperatureCelsius ?? this.temperatureCelsius,
    );
  }
}

/// Manages optional motion cadence detection and weather/solar adaptation.
class ContextAdapterService {
  ContextAdapterService({http.Client? httpClient})
      : _injectedClient = httpClient;

  final http.Client? _injectedClient;
  http.Client? _ownedClient;
  StreamSubscription<AccelerometerEvent>? _accelSub;

  double _smoothedMag = 9.81;
  DateTime? _lastStepAt;
  final List<double> _recentBpms = [];

  void startCadenceStream(void Function(double? bpm) onCadence) {
    _accelSub?.cancel();
    _recentBpms.clear();
    try {
      _accelSub = accelerometerEventStream(
        samplingPeriod: SensorInterval.uiInterval,
      ).listen(
        (event) {
          final double mag = math.sqrt(
            event.x * event.x + event.y * event.y + event.z * event.z,
          );
          final double delta = (mag - _smoothedMag).abs();
          _smoothedMag = _smoothedMag * 0.85 + mag * 0.15;

          final now = DateTime.now();
          if (delta > 2.2) {
            final last = _lastStepAt;
            if (last != null) {
              final int diffMs = now.difference(last).inMilliseconds;
              if (diffMs >= 320 && diffMs <= 1150) {
                final double instantBpm = 60000.0 / diffMs;
                _recentBpms.add(instantBpm);
                if (_recentBpms.length > 6) {
                  _recentBpms.removeAt(0);
                }
                final avg =
                    _recentBpms.reduce((a, b) => a + b) / _recentBpms.length;
                onCadence(avg.clamp(68.0, 170.0));
              } else if (diffMs > 2500) {
                _recentBpms.clear();
                onCadence(null);
              }
            }
            _lastStepAt = now;
          } else if (_lastStepAt != null &&
              now.difference(_lastStepAt!).inSeconds > 4) {
            _recentBpms.clear();
            onCadence(null);
          }
        },
        onError: (_) => onCadence(null),
      );
    } catch (_) {
      onCadence(null);
    }
  }

  void stopCadenceStream() {
    _accelSub?.cancel();
    _accelSub = null;
    _recentBpms.clear();
  }

  /// Fetches current weather via Open-Meteo (keyless) with offline fallback.
  Future<({WeatherMood mood, double? tempC})> fetchWeather({
    required double latitude,
    required double longitude,
  }) async {
    try {
      final uri = Uri.parse(
        'https://api.open-meteo.com/v1/forecast'
        '?latitude=${latitude.toStringAsFixed(3)}'
        '&longitude=${longitude.toStringAsFixed(3)}'
        '&current=temperature_2m,weather_code',
      );
      final client = _injectedClient ?? (_ownedClient ??= http.Client());
      final resp =
          await client.get(uri).timeout(const Duration(seconds: 5));
      if (resp.statusCode == 200) {
        final jsonMap = jsonDecode(resp.body) as Map<String, dynamic>;
        final current = jsonMap['current'] as Map<String, dynamic>?;
        if (current != null) {
          final int code = (current['weather_code'] as num?)?.toInt() ?? 0;
          final double? temp =
              (current['temperature_2m'] as num?)?.toDouble();
          return (mood: SolarCalculator.moodFromWmoCode(code), tempC: temp);
        }
      }
    } catch (_) {
      // Offline / timeout fallback preserves smooth local operation.
    }
    return (mood: WeatherMood.partlyCloudy, tempC: null);
  }

  void dispose() {
    stopCadenceStream();
    _ownedClient?.close();
    _ownedClient = null;
  }
}
