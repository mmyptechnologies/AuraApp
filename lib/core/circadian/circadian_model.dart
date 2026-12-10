import 'dart:math' as math;

enum CircadianPhase {
  dawnRamp('Morning Rise'),
  peakFlow('Peak Flow'),
  afternoonDip('Afternoon Trough'),
  eveningWindDown('Evening Wind-Down'),
  deepNight('Night Rest');

  const CircadianPhase(this.label);
  final String label;
}

class CircadianSnapshot {
  const CircadianSnapshot({
    required this.energyIndex,
    required this.ultradianPhase,
    required this.phase,
    required this.bpmFactor,
    required this.brightnessFactor,
    required this.densityFactor,
  });

  /// Normalized biological energy in [0.0, 1.0].
  final double energyIndex;

  /// Position in the ~110-minute ultradian rest-activity loop [0.0, 1.0].
  final double ultradianPhase;

  final CircadianPhase phase;

  /// Modulates generative tempo subtly (0.85..1.12).
  final double bpmFactor;

  /// Modulates low-pass filter cutoff brightness (0.55..1.15).
  final double brightnessFactor;

  /// Modulates melodic event density (0.50..1.10).
  final double densityFactor;
}

/// Pure-Dart 24h circadian + 110-minute ultradian modulator.
/// Works 100% offline using local clock and user wake/sleep schedule.
class CircadianModel {
  const CircadianModel({
    this.wakeHour = 7,
    this.sleepHour = 23,
  });

  final int wakeHour;
  final int sleepHour;

  CircadianSnapshot evaluate(DateTime now) {
    final double hour =
        now.hour + now.minute / 60.0 + now.second / 3600.0;

    // Hours elapsed since wake time wrapped to [0, 24)
    final double sinceWake = (hour - wakeHour + 24.0) % 24.0;
    final double awakeSpan = ((sleepHour - wakeHour + 24) % 24).toDouble();
    final double effectiveAwakeSpan = awakeSpan < 8 ? 16.0 : awakeSpan;

    // Base circadian envelope: rises after wake, dips mid-afternoon (~7h post-wake),
    // rebounds softly, then falls into melatonin wind-down.
    double circadianEnergy;
    if (sinceWake <= effectiveAwakeSpan) {
      final double p = sinceWake / effectiveAwakeSpan; // 0..1 awake window
      final double mainArc = math.sin(p * math.pi);
      // Post-lunch dip centered around p ~= 0.45
      final double dip = 0.18 * math.exp(-math.pow((p - 0.45) / 0.12, 2));
      circadianEnergy = (0.28 + 0.72 * mainArc - dip).clamp(0.08, 1.0);
    } else {
      final double sleepPos =
          (sinceWake - effectiveAwakeSpan) / (24.0 - effectiveAwakeSpan);
      circadianEnergy = (0.22 * (1.0 - math.sin(sleepPos * math.pi)))
          .clamp(0.05, 0.25);
    }

    // ~110-minute ultradian oscillation anchored to wake time.
    final double minutesSinceWake = sinceWake * 60.0;
    final double ultradianPhase = (minutesSinceWake % 110.0) / 110.0;
    final double ultradianWave =
        0.5 + 0.5 * math.sin(ultradianPhase * 2 * math.pi - math.pi / 2);

    final double energyIndex =
        (0.78 * circadianEnergy + 0.22 * ultradianWave).clamp(0.05, 1.0);

    final CircadianPhase phase = _classifyPhase(sinceWake, effectiveAwakeSpan);

    return CircadianSnapshot(
      energyIndex: energyIndex,
      ultradianPhase: ultradianPhase,
      phase: phase,
      bpmFactor: 0.86 + 0.24 * energyIndex,
      brightnessFactor: 0.55 + 0.60 * energyIndex,
      densityFactor: 0.50 + 0.60 * energyIndex,
    );
  }

  CircadianPhase _classifyPhase(double sinceWake, double awakeSpan) {
    if (sinceWake > awakeSpan) return CircadianPhase.deepNight;
    final double p = sinceWake / awakeSpan;
    if (p < 0.18) return CircadianPhase.dawnRamp;
    if (p < 0.38) return CircadianPhase.peakFlow;
    if (p < 0.56) return CircadianPhase.afternoonDip;
    if (p < 0.82) return CircadianPhase.peakFlow;
    return CircadianPhase.eveningWindDown;
  }
}
