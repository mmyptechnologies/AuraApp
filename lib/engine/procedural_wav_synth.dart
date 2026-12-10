import 'dart:math' as math;
import 'dart:typed_data';

import 'sound_mode.dart';

/// Pure-Dart procedural PCM WAV generator for self-contained, zero-asset,
/// seamless generative audio layers loaded directly into SoLoud memory.
class ProceduralWavSynth {
  const ProceduralWavSynth._();

  static const int sampleRate = 44100;
  static const int channels = 2;

  /// Synthesizes any of the 6 colored noise profiles as a seamless stereo WAV.
  static Uint8List buildColoredNoiseWav(
    ColoredNoiseType type, {
    double durationSeconds = 4.0,
    int seed = 1337,
  }) {
    switch (type) {
      case ColoredNoiseType.pink:
        return buildSeamlessPinkNoiseWav(
          durationSeconds: durationSeconds,
          seed: seed,
        );
      case ColoredNoiseType.brown:
        return buildSeamlessBrownNoiseWav(
          durationSeconds: durationSeconds,
          seed: seed + 101,
        );
      case ColoredNoiseType.white:
        return _buildWhiteNoiseWav(
          durationSeconds: durationSeconds,
          seed: seed + 202,
        );
      case ColoredNoiseType.blue:
        return _buildDifferentiatedNoiseWav(
          durationSeconds: durationSeconds,
          order: 1,
          gain: 0.14,
          seed: seed + 303,
        );
      case ColoredNoiseType.violet:
        return _buildDifferentiatedNoiseWav(
          durationSeconds: durationSeconds,
          order: 2,
          gain: 0.08,
          seed: seed + 404,
        );
      case ColoredNoiseType.grey:
        return _buildGreyNoiseWav(
          durationSeconds: durationSeconds,
          seed: seed + 505,
        );
    }
  }

  /// Synthesizes procedural nature layers (Rain, Wind, Ocean) seamlessly.
  static Uint8List buildNatureLayerWav(
    NatureLayerType type, {
    double durationSeconds = 6.0,
    int seed = 7777,
  }) {
    switch (type) {
      case NatureLayerType.none:
        return Uint8List(0);
      case NatureLayerType.rain:
        return _buildRainWav(durationSeconds: durationSeconds, seed: seed);
      case NatureLayerType.wind:
        return _buildWindWav(durationSeconds: durationSeconds, seed: seed + 11);
      case NatureLayerType.ocean:
        return _buildOceanWav(
          durationSeconds: durationSeconds,
          seed: seed + 22,
        );
    }
  }

  /// Generates a seamless stereo pink-noise loop (Paul Kellet filter).
  static Uint8List buildSeamlessPinkNoiseWav({
    double durationSeconds = 4.0,
    int seed = 1337,
  }) {
    final int frames = (sampleRate * durationSeconds).round();
    final rng = math.Random(seed);
    final left = Float64List(frames);
    final right = Float64List(frames);

    _fillPinkChannel(left, rng);
    _fillPinkChannel(right, rng);
    _applySeamlessLoopCrossfade(
      left,
      right,
      fadeFrames: (sampleRate * 0.35).round(),
    );

    return _encodeStereoWav16(left, right, gain: 0.24);
  }

  /// Generates a seamless stereo warm brown-noise loop with gentle
  /// delta-range breathing modulation (~0.35 Hz).
  static Uint8List buildSeamlessBrownNoiseWav({
    double durationSeconds = 4.0,
    int seed = 4242,
  }) {
    final int frames = (sampleRate * durationSeconds).round();
    final rng = math.Random(seed);
    final left = Float64List(frames);
    final right = Float64List(frames);

    _fillBrownChannel(left, rng);
    _fillBrownChannel(right, rng);
    _applySeamlessLoopCrossfade(
      left,
      right,
      fadeFrames: (sampleRate * 0.4).round(),
    );

    const int cycles = 2;
    for (int i = 0; i < frames; i++) {
      final double env =
          0.84 + 0.16 * math.sin(2 * math.pi * cycles * i / frames);
      left[i] *= env;
      right[i] *= env;
    }

    return _encodeStereoWav16(left, right, gain: 0.34);
  }

  static Uint8List _buildWhiteNoiseWav({
    double durationSeconds = 4.0,
    int seed = 1539,
  }) {
    final int frames = (sampleRate * durationSeconds).round();
    final rng = math.Random(seed);
    final left = Float64List(frames);
    final right = Float64List(frames);
    for (int i = 0; i < frames; i++) {
      left[i] = rng.nextDouble() * 2.0 - 1.0;
      right[i] = rng.nextDouble() * 2.0 - 1.0;
    }
    _applySeamlessLoopCrossfade(
      left,
      right,
      fadeFrames: (sampleRate * 0.25).round(),
    );
    return _encodeStereoWav16(left, right, gain: 0.12);
  }

  /// Blue (+3 dB/oct) & Violet (+6 dB/oct) via first/second difference.
  static Uint8List _buildDifferentiatedNoiseWav({
    required double durationSeconds,
    required int order,
    required double gain,
    required int seed,
  }) {
    final int frames = (sampleRate * durationSeconds).round();
    final rng = math.Random(seed);
    final left = Float64List(frames);
    final right = Float64List(frames);

    double prevL1 = 0, prevL2 = 0, prevR1 = 0, prevR2 = 0;
    for (int i = 0; i < frames; i++) {
      final wL = rng.nextDouble() * 2.0 - 1.0;
      final wR = rng.nextDouble() * 2.0 - 1.0;
      final d1L = wL - prevL1;
      final d1R = wR - prevR1;
      if (order == 1) {
        left[i] = d1L * 0.55;
        right[i] = d1R * 0.55;
      } else {
        left[i] = (d1L - prevL2) * 0.32;
        right[i] = (d1R - prevR2) * 0.32;
      }
      prevL2 = d1L;
      prevR2 = d1R;
      prevL1 = wL;
      prevR1 = wR;
    }
    _applySeamlessLoopCrossfade(
      left,
      right,
      fadeFrames: (sampleRate * 0.25).round(),
    );
    return _encodeStereoWav16(left, right, gain: gain);
  }

  /// Grey noise: inverted A-weighted curve (blends warm brown lows + bright highs).
  static Uint8List _buildGreyNoiseWav({
    double durationSeconds = 4.0,
    int seed = 1842,
  }) {
    final int frames = (sampleRate * durationSeconds).round();
    final rng = math.Random(seed);
    final left = Float64List(frames);
    final right = Float64List(frames);

    final brownL = Float64List(frames);
    final brownR = Float64List(frames);
    _fillBrownChannel(brownL, rng);
    _fillBrownChannel(brownR, rng);

    double prevL = 0, prevR = 0;
    for (int i = 0; i < frames; i++) {
      final wL = rng.nextDouble() * 2.0 - 1.0;
      final wR = rng.nextDouble() * 2.0 - 1.0;
      final highL = (wL - prevL) * 0.28;
      final highR = (wR - prevR) * 0.28;
      prevL = wL;
      prevR = wR;
      left[i] = brownL[i] * 0.65 + highL;
      right[i] = brownR[i] * 0.65 + highR;
    }
    _applySeamlessLoopCrossfade(
      left,
      right,
      fadeFrames: (sampleRate * 0.3).round(),
    );
    return _encodeStereoWav16(left, right, gain: 0.22);
  }

  /// Procedural rainfall: filtered pink air + stochastic soft droplet transients.
  static Uint8List _buildRainWav({
    double durationSeconds = 6.0,
    int seed = 7777,
  }) {
    final int frames = (sampleRate * durationSeconds).round();
    final rng = math.Random(seed);
    final left = Float64List(frames);
    final right = Float64List(frames);

    _fillPinkChannel(left, rng);
    _fillPinkChannel(right, rng);

    // Add soft stochastic raindrop ticks across stereo field
    final int dropCount = (durationSeconds * 55).round();
    for (int d = 0; d < dropCount; d++) {
      final int start = rng.nextInt(frames - 1800);
      final double pan = rng.nextDouble(); // 0=L, 1=R
      final double freq = 1400.0 + rng.nextDouble() * 2600.0;
      final double amp = 0.08 + rng.nextDouble() * 0.14;
      for (int k = 0; k < 1400; k++) {
        final double t = k / sampleRate;
        final double env = math.exp(-t * 140.0);
        final double s = math.sin(2 * math.pi * freq * t) * env * amp;
        left[start + k] += s * (1.0 - pan * 0.65);
        right[start + k] += s * (0.35 + pan * 0.65);
      }
    }

    _applySeamlessLoopCrossfade(
      left,
      right,
      fadeFrames: (sampleRate * 0.45).round(),
    );
    return _encodeStereoWav16(left, right, gain: 0.28);
  }

  /// Procedural canyon wind: slow stereo LFO sweeping filtered noise warmth.
  static Uint8List _buildWindWav({
    double durationSeconds = 6.0,
    int seed = 7788,
  }) {
    final int frames = (sampleRate * durationSeconds).round();
    final rng = math.Random(seed);
    final left = Float64List(frames);
    final right = Float64List(frames);
    _fillPinkChannel(left, rng);
    _fillPinkChannel(right, rng);

    double lpL = 0, lpR = 0;
    for (int i = 0; i < frames; i++) {
      final double phase = 2 * math.pi * i / frames;
      final double alphaL = 0.03 + 0.055 * (0.5 + 0.5 * math.sin(phase));
      final double alphaR =
          0.03 + 0.055 * (0.5 + 0.5 * math.sin(phase + 0.9));
      lpL = lpL + alphaL * (left[i] - lpL);
      lpR = lpR + alphaR * (right[i] - lpR);
      final double swell = 0.65 + 0.35 * math.sin(phase);
      left[i] = lpL * 2.2 * swell;
      right[i] = lpR * 2.2 * swell;
    }

    _applySeamlessLoopCrossfade(
      left,
      right,
      fadeFrames: (sampleRate * 0.5).round(),
    );
    return _encodeStereoWav16(left, right, gain: 0.34);
  }

  /// Procedural ocean surf: deep brown-pink wash modulated by a slow wave arc.
  static Uint8List _buildOceanWav({
    double durationSeconds = 6.0,
    int seed = 7799,
  }) {
    final int frames = (sampleRate * durationSeconds).round();
    final rng = math.Random(seed);
    final left = Float64List(frames);
    final right = Float64List(frames);
    _fillBrownChannel(left, rng);
    _fillBrownChannel(right, rng);

    final pinkL = Float64List(frames);
    final pinkR = Float64List(frames);
    _fillPinkChannel(pinkL, rng);
    _fillPinkChannel(pinkR, rng);

    for (int i = 0; i < frames; i++) {
      final double tNorm = i / frames;
      final double crest = math.pow(0.5 - 0.5 * math.cos(2 * math.pi * tNorm), 1.6).toDouble();
      left[i] = left[i] * (0.45 + 0.65 * crest) + pinkL[i] * 0.38 * crest;
      right[i] = right[i] * (0.45 + 0.65 * crest) + pinkR[i] * 0.38 * crest;
    }

    _applySeamlessLoopCrossfade(
      left,
      right,
      fadeFrames: (sampleRate * 0.5).round(),
    );
    return _encodeStereoWav16(left, right, gain: 0.34);
  }

  /// Generates a warm harmonic stereo drone pad seamlessly looping at [rootHz].
  static Uint8List buildSeamlessPadDroneWav({
    required double rootHz,
    double durationSeconds = 8.0,
  }) {
    final int frames = (sampleRate * durationSeconds).round();
    final left = Float64List(frames);
    final right = Float64List(frames);

    final double f1 = _snapToLoop(rootHz, durationSeconds);
    final double f2 = _snapToLoop(rootHz * 1.5, durationSeconds);
    final double f3 = _snapToLoop(rootHz * 2.0, durationSeconds);
    final double fBeatL = _snapToLoop(rootHz + 0.25, durationSeconds);
    final double fBeatR = _snapToLoop(rootHz - 0.25, durationSeconds);

    for (int i = 0; i < frames; i++) {
      final double t = i / sampleRate;
      final double swell =
          0.82 + 0.18 * math.sin(2 * math.pi * (i / frames));

      final double base = 0.52 * math.sin(2 * math.pi * f1 * t) +
          0.22 * math.sin(2 * math.pi * f2 * t) +
          0.14 * math.sin(2 * math.pi * f3 * t);

      left[i] = (base + 0.14 * math.sin(2 * math.pi * fBeatL * t)) * swell;
      right[i] = (base + 0.14 * math.sin(2 * math.pi * fBeatR * t)) * swell;
    }

    return _encodeStereoWav16(left, right, gain: 0.36);
  }

  /// Generates a soft, bell-like felt chime at [freqHz] for pentatonic events.
  static Uint8List buildPentatonicChimeWav({
    required double freqHz,
    double durationSeconds = 2.6,
  }) {
    final int frames = (sampleRate * durationSeconds).round();
    final left = Float64List(frames);
    final right = Float64List(frames);

    const double attackSec = 0.022;
    for (int i = 0; i < frames; i++) {
      final double t = i / sampleRate;
      final double attack = (t / attackSec).clamp(0.0, 1.0);
      final double decay = math.exp(-t * 2.1);
      final double env = attack * decay;

      final double fund = math.sin(2 * math.pi * freqHz * t);
      final double overtone =
          0.22 * math.sin(2 * math.pi * (freqHz * 2.0) * t) * math.exp(-t * 3.8);
      final double shimmer =
          0.08 * math.sin(2 * math.pi * (freqHz * 3.0) * t) * math.exp(-t * 5.0);

      final double sample = (fund + overtone + shimmer) * env;
      left[i] = sample;
      right[i] = (fund * 0.96 + overtone + shimmer) * env;
    }

    return _encodeStereoWav16(left, right, gain: 0.32);
  }

  /// Generates a muted, warm tactile pulse for Focus & Move rhythmic pacing.
  static Uint8List buildSoftPulseWav() {
    const double durationSeconds = 0.11;
    final int frames = (sampleRate * durationSeconds).round();
    final left = Float64List(frames);
    final right = Float64List(frames);

    for (int i = 0; i < frames; i++) {
      final double t = i / sampleRate;
      final double attack = (t / 0.004).clamp(0.0, 1.0);
      final double env = attack * math.exp(-t * 42.0);
      final double freq = 145.0 - 55.0 * (t / durationSeconds);
      final double s = math.sin(2 * math.pi * freq * t) * env;
      left[i] = s;
      right[i] = s;
    }

    return _encodeStereoWav16(left, right, gain: 0.28);
  }

  static double _snapToLoop(double hz, double durationSeconds) {
    final int cycles = math.max(1, (hz * durationSeconds).round());
    return cycles / durationSeconds;
  }

  static void _fillPinkChannel(Float64List out, math.Random rng) {
    double b0 = 0, b1 = 0, b2 = 0, b3 = 0, b4 = 0, b5 = 0, b6 = 0;
    for (int i = 0; i < out.length; i++) {
      final double white = rng.nextDouble() * 2.0 - 1.0;
      b0 = 0.99886 * b0 + white * 0.0555179;
      b1 = 0.99332 * b1 + white * 0.0750759;
      b2 = 0.96900 * b2 + white * 0.1538520;
      b3 = 0.86650 * b3 + white * 0.3104856;
      b4 = 0.55000 * b4 + white * 0.5329522;
      b5 = -0.7616 * b5 - white * 0.0168980;
      out[i] = (b0 + b1 + b2 + b3 + b4 + b5 + b6 + white * 0.5362) * 0.11;
      b6 = white * 0.115926;
    }
  }

  static void _fillBrownChannel(Float64List out, math.Random rng) {
    double lastOut = 0.0;
    for (int i = 0; i < out.length; i++) {
      final double white = rng.nextDouble() * 2.0 - 1.0;
      lastOut = (lastOut + (0.02 * white)) / 1.02;
      out[i] = lastOut * 3.2;
    }
  }

  static void _applySeamlessLoopCrossfade(
    Float64List left,
    Float64List right, {
    required int fadeFrames,
  }) {
    final int n = left.length;
    final int f = math.min(fadeFrames, n ~/ 4);
    for (int i = 0; i < f; i++) {
      final double alpha = i / f;
      final int tailIdx = n - f + i;
      left[i] = left[i] * alpha + left[tailIdx] * (1.0 - alpha);
      right[i] = right[i] * alpha + right[tailIdx] * (1.0 - alpha);
    }
  }

  static Uint8List _encodeStereoWav16(
    Float64List left,
    Float64List right, {
    double gain = 1.0,
  }) {
    final int frames = left.length;
    final int dataBytes = frames * channels * 2;
    final byteData = ByteData(44 + dataBytes);

    byteData.setUint8(0, 0x52);
    byteData.setUint8(1, 0x49);
    byteData.setUint8(2, 0x46);
    byteData.setUint8(3, 0x46);
    byteData.setUint32(4, 36 + dataBytes, Endian.little);
    byteData.setUint8(8, 0x57);
    byteData.setUint8(9, 0x41);
    byteData.setUint8(10, 0x56);
    byteData.setUint8(11, 0x45);

    byteData.setUint8(12, 0x66);
    byteData.setUint8(13, 0x6D);
    byteData.setUint8(14, 0x74);
    byteData.setUint8(15, 0x20);
    byteData.setUint32(16, 16, Endian.little);
    byteData.setUint16(20, 1, Endian.little);
    byteData.setUint16(22, channels, Endian.little);
    byteData.setUint32(24, sampleRate, Endian.little);
    byteData.setUint32(28, sampleRate * channels * 2, Endian.little);
    byteData.setUint16(32, channels * 2, Endian.little);
    byteData.setUint16(34, 16, Endian.little);

    byteData.setUint8(36, 0x64);
    byteData.setUint8(37, 0x61);
    byteData.setUint8(38, 0x74);
    byteData.setUint8(39, 0x61);
    byteData.setUint32(40, dataBytes, Endian.little);

    int offset = 44;
    for (int i = 0; i < frames; i++) {
      final int lSample =
          (left[i] * gain * 32767.0).round().clamp(-32768, 32767);
      final int rSample =
          (right[i] * gain * 32767.0).round().clamp(-32768, 32767);
      byteData.setInt16(offset, lSample, Endian.little);
      byteData.setInt16(offset + 2, rSample, Endian.little);
      offset += 4;
    }

    return byteData.buffer.asUint8List();
  }
}
