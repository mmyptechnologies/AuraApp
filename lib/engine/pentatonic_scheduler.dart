import 'dart:async';
import 'dart:math' as math;

import '../core/circadian/circadian_model.dart';
import 'sound_mode.dart';

typedef NoteTriggerCallback = void Function({
  required int chimeIndex,
  required double volume,
  required double pan,
});

typedef PulseTriggerCallback = void Function({
  required double volume,
});

/// Probability-driven generative scheduler constrained to pentatonic scales
/// so melodic events remain consonant and non-repetitive.
class PentatonicScheduler {
  PentatonicScheduler({
    required this.onChime,
    required this.onPulse,
    math.Random? random,
  }) : _rng = random ?? math.Random();

  final NoteTriggerCallback onChime;
  final PulseTriggerCallback onPulse;
  final math.Random _rng;

  Timer? _chimeTimer;
  Timer? _pulseTimer;

  AuraMode _mode = AuraMode.focus;
  CircadianSnapshot? _circadian;
  double _intensity = 0.75;
  double? _cadenceBpmOverride;
  bool _spatialOrbit = false;
  double _orbitPhase = 0.0;
  int _lastChimeIndex = 0;
  bool _running = false;

  void start({
    required AuraMode mode,
    required CircadianSnapshot circadian,
    required double intensity,
    double? cadenceBpmOverride,
    bool spatialOrbit = false,
  }) {
    _mode = mode;
    _circadian = circadian;
    _intensity = intensity;
    _cadenceBpmOverride = cadenceBpmOverride;
    _spatialOrbit = spatialOrbit;
    _running = true;

    _scheduleNextChime();
    _restartPulseTimer();
  }

  void update({
    required AuraMode mode,
    required CircadianSnapshot circadian,
    required double intensity,
    double? cadenceBpmOverride,
    bool spatialOrbit = false,
  }) {
    final bool modeChanged = _mode != mode;
    final bool cadenceChanged =
        ((_cadenceBpmOverride ?? 0) - (cadenceBpmOverride ?? 0)).abs() > 4.0;
    _mode = mode;
    _circadian = circadian;
    _intensity = intensity;
    _cadenceBpmOverride = cadenceBpmOverride;
    _spatialOrbit = spatialOrbit;

    if (!_running) return;
    if (modeChanged || cadenceChanged) {
      _restartPulseTimer();
    }
  }

  void stop() {
    _running = false;
    _chimeTimer?.cancel();
    _chimeTimer = null;
    _pulseTimer?.cancel();
    _pulseTimer = null;
  }

  void _scheduleNextChime() {
    _chimeTimer?.cancel();
    if (!_running) return;

    final double density = _circadian?.densityFactor ?? 0.8;
    final int baseWaitMs = switch (_mode) {
      AuraMode.move => 1600,
      AuraMode.focus => 2100,
      AuraMode.study => 2400,
      AuraMode.relax => 2600,
      AuraMode.recovery => 3200,
      AuraMode.sleep => 4200,
    };
    final int jitterMs = _rng.nextInt(1800);
    final int delayMs = (baseWaitMs / (0.6 + 0.6 * density)).round() + jitterMs;

    _chimeTimer = Timer(Duration(milliseconds: delayMs), () {
      if (!_running) return;
      final double prob =
          (_mode.chimeProbability * (0.55 + 0.55 * density)).clamp(0.1, 0.9);
      if (_rng.nextDouble() <= prob) {
        final int scaleLen = _mode.pentatonicHz.length;
        final int step = _rng.nextInt(3) - 1;
        int nextIdx = (_lastChimeIndex + step).clamp(0, scaleLen - 1);
        if (_rng.nextDouble() < 0.30) {
          nextIdx = _rng.nextInt(scaleLen);
        }
        _lastChimeIndex = nextIdx;

        final double vol =
            (0.22 + 0.25 * _rng.nextDouble()) * (0.5 + 0.5 * _intensity);
        double pan;
        if (_spatialOrbit) {
          _orbitPhase += 0.75;
          pan = math.sin(_orbitPhase) * 0.85;
        } else {
          pan = (_rng.nextDouble() * 1.1) - 0.55;
        }
        onChime(chimeIndex: nextIdx, volume: vol, pan: pan);
      }
      _scheduleNextChime();
    });
  }

  void _restartPulseTimer() {
    _pulseTimer?.cancel();
    if (!_running || _mode.baseBpm <= 0 || _mode.pulseGain <= 0) {
      return;
    }

    final double base = (_mode == AuraMode.move && _cadenceBpmOverride != null)
        ? _cadenceBpmOverride!
        : _mode.baseBpm * (_circadian?.bpmFactor ?? 1.0);
    final double clampedBpm = base.clamp(55.0, 175.0);
    final int intervalMs = (60000 / clampedBpm).round().clamp(330, 1400);

    int beatCounter = 0;
    _pulseTimer = Timer.periodic(Duration(milliseconds: intervalMs), (_) {
      if (!_running || _mode.pulseGain <= 0) return;
      final bool accent = beatCounter % 4 == 0;
      beatCounter++;
      final double vol = _mode.pulseGain *
          (accent ? 1.0 : 0.58) *
          (0.45 + 0.55 * _intensity);
      onPulse(volume: vol);
    });
  }

  void dispose() {
    stop();
  }
}
