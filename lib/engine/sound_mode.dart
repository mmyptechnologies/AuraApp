import '../core/theme/aura_colors.dart';

enum AuraMode {
  focus(
    title: 'Focus',
    subtitle: 'Deep cognitive flow',
    tagline: 'Rhythmic entrainment & distraction masking',
    palette: AuraModePalette.focus,
    baseBpm: 104.0,
    baseCutoffHz: 3400.0,
    droneGain: 0.42,
    noiseGain: 0.16,
    chimeProbability: 0.55,
    pulseGain: 0.22,
    reverbWet: 0.28,
    rootHz: 130.81, // C3
    pentatonicHz: [261.63, 293.66, 329.63, 392.00, 440.00, 523.25, 659.25],
    defaultNoise: ColoredNoiseType.pink,
    isPremium: false,
  ),
  sleep(
    title: 'Sleep',
    subtitle: 'Delta-paced descent',
    tagline: 'Warm low-pass drones & modulated brown noise',
    palette: AuraModePalette.sleep,
    baseBpm: 0.0,
    baseCutoffHz: 620.0,
    droneGain: 0.50,
    noiseGain: 0.28,
    chimeProbability: 0.22,
    pulseGain: 0.0,
    reverbWet: 0.52,
    rootHz: 98.00, // G2
    pentatonicHz: [196.00, 220.00, 246.94, 293.66, 329.63, 392.00],
    defaultNoise: ColoredNoiseType.brown,
    isPremium: false,
  ),
  relax(
    title: 'Relax',
    subtitle: 'Unwind & reset',
    tagline: 'Soft harmonic swells & spacious calm',
    palette: AuraModePalette.relax,
    baseBpm: 58.0,
    baseCutoffHz: 1850.0,
    droneGain: 0.46,
    noiseGain: 0.14,
    chimeProbability: 0.42,
    pulseGain: 0.0,
    reverbWet: 0.45,
    rootHz: 110.00, // A2
    pentatonicHz: [220.00, 261.63, 293.66, 329.63, 392.00, 440.00, 523.25],
    defaultNoise: ColoredNoiseType.pink,
    isPremium: false,
  ),
  study(
    title: 'Study',
    subtitle: 'Calm reading clarity',
    tagline: 'Balanced low-distraction keys & grey-noise sheen',
    palette: AuraModePalette.study,
    baseBpm: 82.0,
    baseCutoffHz: 2600.0,
    droneGain: 0.38,
    noiseGain: 0.18,
    chimeProbability: 0.38,
    pulseGain: 0.10,
    reverbWet: 0.34,
    rootHz: 146.83, // D3
    pentatonicHz: [293.66, 329.63, 392.00, 440.00, 523.25, 587.33],
    defaultNoise: ColoredNoiseType.grey,
    isPremium: true,
  ),
  recovery(
    title: 'Recovery',
    subtitle: 'Nervous system reset',
    tagline: 'Warm restorative swells & minimal density',
    palette: AuraModePalette.recovery,
    baseBpm: 50.0,
    baseCutoffHz: 1250.0,
    droneGain: 0.50,
    noiseGain: 0.20,
    chimeProbability: 0.30,
    pulseGain: 0.0,
    reverbWet: 0.56,
    rootHz: 116.54, // A#2
    pentatonicHz: [233.08, 261.63, 293.66, 349.23, 392.00, 466.16],
    defaultNoise: ColoredNoiseType.brown,
    isPremium: true,
  ),
  move(
    title: 'Move',
    subtitle: 'Cadence-synced momentum',
    tagline: 'Adaptive tempo aligned with walking & running pace',
    palette: AuraModePalette.move,
    baseBpm: 116.0,
    baseCutoffHz: 4600.0,
    droneGain: 0.36,
    noiseGain: 0.12,
    chimeProbability: 0.62,
    pulseGain: 0.34,
    reverbWet: 0.22,
    rootHz: 164.81, // E3
    pentatonicHz: [329.63, 392.00, 440.00, 493.88, 587.33, 659.25],
    defaultNoise: ColoredNoiseType.blue,
    isPremium: true,
  );

  const AuraMode({
    required this.title,
    required this.subtitle,
    required this.tagline,
    required this.palette,
    required this.baseBpm,
    required this.baseCutoffHz,
    required this.droneGain,
    required this.noiseGain,
    required this.chimeProbability,
    required this.pulseGain,
    required this.reverbWet,
    required this.rootHz,
    required this.pentatonicHz,
    required this.defaultNoise,
    required this.isPremium,
  });

  final String title;
  final String subtitle;
  final String tagline;
  final AuraModePalette palette;
  final double baseBpm;
  final double baseCutoffHz;
  final double droneGain;
  final double noiseGain;
  final double chimeProbability;
  final double pulseGain;
  final double reverbWet;
  final double rootHz;
  final List<double> pentatonicHz;
  final ColoredNoiseType defaultNoise;
  final bool isPremium;
}

enum ColoredNoiseType {
  pink('Pink', 'Balanced organic masking', false),
  brown('Brown', 'Deep warm rumble for sleep', false),
  white('White', 'Full-spectrum crisp masking', true),
  grey('Grey', 'Psychoacoustic equal loudness', true),
  blue('Blue', 'Bright crisp air for focus', true),
  violet('Violet', 'High-frequency clarity', true);

  const ColoredNoiseType(this.label, this.description, this.isPremium);
  final String label;
  final String description;
  final bool isPremium;
}

enum NatureLayerType {
  none('Off', 'Pure synthesis only', false),
  rain('Rain', 'Soft rainfall droplets', true),
  wind('Wind', 'Breezy canyon air', true),
  ocean('Ocean', 'Slow tidal surf swells', true);

  const NatureLayerType(this.label, this.description, this.isPremium);
  final String label;
  final String description;
  final bool isPremium;
}
