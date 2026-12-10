import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_soloud/flutter_soloud.dart';

import '../core/circadian/circadian_model.dart';
import 'pentatonic_scheduler.dart';
import 'procedural_wav_synth.dart';
import 'sound_mode.dart';

/// Abstract generative audio engine contract so UI and tests are decoupled
/// from native C++ SoLoud bindings when running headless tests.
abstract class AuraAudioEngine {
  Future<void> initialize();
  Future<void> play({
    required AuraMode mode,
    required CircadianSnapshot circadian,
    required double intensity,
    ColoredNoiseType? noiseType,
    double noiseBalance = 0.5,
    NatureLayerType natureLayer = NatureLayerType.none,
    double natureBalance = 0.45,
    double weatherBrightnessFactor = 1.0,
    double? cadenceBpmOverride,
    bool spatialOrbit = false,
  });
  Future<void> updateParameters({
    required AuraMode mode,
    required CircadianSnapshot circadian,
    required double intensity,
    ColoredNoiseType? noiseType,
    double noiseBalance = 0.5,
    NatureLayerType natureLayer = NatureLayerType.none,
    double natureBalance = 0.45,
    double weatherBrightnessFactor = 1.0,
    double? cadenceBpmOverride,
    bool spatialOrbit = false,
  });
  Future<void> triggerWakeRamp({
    required CircadianSnapshot circadian,
    Duration rampDuration = const Duration(seconds: 25),
  });
  Future<void> pause();
  Future<void> fadeOutAndPause({Duration duration});
  double sampleOutputRms();
  Future<void> dispose();
}

/// Real-time multi-layer generative DSP engine powered by C++ SoLoud via FFI.
class SoLoudAuraAudioEngine implements AuraAudioEngine {
  SoLoudAuraAudioEngine();

  final SoLoud _soloud = SoLoud.instance;
  AudioData? _audioData;
  late final PentatonicScheduler _scheduler = PentatonicScheduler(
    onChime: _triggerChime,
    onPulse: _triggerPulse,
  );

  bool _initialized = false;
  bool _isPlaying = false;
  AuraMode _currentMode = AuraMode.focus;
  ColoredNoiseType _currentNoise = ColoredNoiseType.pink;
  NatureLayerType _currentNature = NatureLayerType.none;

  // Pre-synthesized and lazily-cached audio sources in SoLoud C++ memory
  final Map<ColoredNoiseType, AudioSource> _noiseSources = {};
  final Map<NatureLayerType, AudioSource> _natureSources = {};
  final Map<AuraMode, AudioSource> _droneSources = {};
  final Map<AuraMode, List<AudioSource>> _chimeSources = {};
  AudioSource? _pulseSrc;

  // Active protected voice handles
  SoundHandle? _droneHandle;
  SoundHandle? _noiseHandle;
  SoundHandle? _natureHandle;

  @override
  Future<void> initialize() async {
    if (_initialized) return;

    await _soloud.init(
      sampleRate: ProceduralWavSynth.sampleRate,
      channels: Channels.stereo,
      lowLatency: false,
    );
    _soloud.setMaxActiveVoiceCount(28);
    _soloud.setVisualizationEnabled(true);
    _soloud.setFftSmoothing(0.85);
    _audioData = AudioData(GetSamplesKind.wave);

    _soloud.filters.biquadResonantFilter.activate();
    _soloud.filters.biquadResonantFilter.type.value = 0.0; // LOWPASS
    _soloud.filters.biquadResonantFilter.wet.value = 1.0;
    _soloud.filters.biquadResonantFilter.resonance.value = 0.6;
    _soloud.filters.biquadResonantFilter.frequency.value =
        AuraMode.focus.baseCutoffHz;

    _soloud.filters.freeverbFilter.activate();
    _soloud.filters.freeverbFilter.roomSize.value = 0.78;
    _soloud.filters.freeverbFilter.damp.value = 0.55;
    _soloud.filters.freeverbFilter.width.value = 0.9;
    _soloud.filters.freeverbFilter.wet.value = AuraMode.focus.reverbWet;

    // Synthesize core buffers off UI thread; extra noises/nature synthesize lazily.
    final synthesized = await compute(_synthesizeCoreBuffers, null);

    _noiseSources[ColoredNoiseType.pink] =
        await _soloud.loadMem('aura_noise_pink', synthesized.pinkNoise);
    _noiseSources[ColoredNoiseType.brown] =
        await _soloud.loadMem('aura_noise_brown', synthesized.brownNoise);
    _pulseSrc = await _soloud.loadMem('aura_pulse', synthesized.pulse);

    for (final mode in AuraMode.values) {
      _droneSources[mode] = await _soloud.loadMem(
        'aura_drone_${mode.name}',
        synthesized.drones[mode]!,
      );
      final chimes = <AudioSource>[];
      final chimeBytesList = synthesized.chimes[mode]!;
      for (int i = 0; i < chimeBytesList.length; i++) {
        chimes.add(
          await _soloud.loadMem('aura_chime_${mode.name}_$i', chimeBytesList[i]),
        );
      }
      _chimeSources[mode] = chimes;
    }

    _initialized = true;
  }

  Future<AudioSource> _ensureNoiseSource(ColoredNoiseType type) async {
    final existing = _noiseSources[type];
    if (existing != null) return existing;
    final bytes = await compute(_synthesizeSingleNoise, type);
    final src = await _soloud.loadMem('aura_noise_${type.name}', bytes);
    _noiseSources[type] = src;
    return src;
  }

  Future<AudioSource?> _ensureNatureSource(NatureLayerType type) async {
    if (type == NatureLayerType.none) return null;
    final existing = _natureSources[type];
    if (existing != null) return existing;
    final bytes = await compute(_synthesizeSingleNature, type);
    final src = await _soloud.loadMem('aura_nature_${type.name}', bytes);
    _natureSources[type] = src;
    return src;
  }

  @override
  Future<void> play({
    required AuraMode mode,
    required CircadianSnapshot circadian,
    required double intensity,
    ColoredNoiseType? noiseType,
    double noiseBalance = 0.5,
    NatureLayerType natureLayer = NatureLayerType.none,
    double natureBalance = 0.45,
    double weatherBrightnessFactor = 1.0,
    double? cadenceBpmOverride,
    bool spatialOrbit = false,
  }) async {
    if (!_initialized) {
      await initialize();
    }

    final resolvedNoise = noiseType ?? mode.defaultNoise;
    _currentMode = mode;
    _currentNoise = resolvedNoise;
    _currentNature = natureLayer;

    _soloud.setGlobalVolume(1.0);
    await _crossfadeBeds(
      mode: mode,
      intensity: intensity,
      noiseType: resolvedNoise,
      noiseBalance: noiseBalance,
      natureLayer: natureLayer,
      natureBalance: natureBalance,
    );
    _applySpatialOrbit(spatialOrbit);
    _applyFilters(
      mode: mode,
      circadian: circadian,
      weatherBrightnessFactor: weatherBrightnessFactor,
    );

    _isPlaying = true;
    _scheduler.start(
      mode: mode,
      circadian: circadian,
      intensity: intensity,
      cadenceBpmOverride: cadenceBpmOverride,
      spatialOrbit: spatialOrbit,
    );
  }

  @override
  Future<void> updateParameters({
    required AuraMode mode,
    required CircadianSnapshot circadian,
    required double intensity,
    ColoredNoiseType? noiseType,
    double noiseBalance = 0.5,
    NatureLayerType natureLayer = NatureLayerType.none,
    double natureBalance = 0.45,
    double weatherBrightnessFactor = 1.0,
    double? cadenceBpmOverride,
    bool spatialOrbit = false,
  }) async {
    if (!_initialized) return;

    final resolvedNoise = noiseType ?? mode.defaultNoise;
    final bool modeChanged = _currentMode != mode;
    final bool noiseChanged = _currentNoise != resolvedNoise;
    final bool natureChanged = _currentNature != natureLayer;

    _currentMode = mode;
    _currentNoise = resolvedNoise;
    _currentNature = natureLayer;

    if (_isPlaying) {
      if (modeChanged || noiseChanged || natureChanged) {
        await _crossfadeBeds(
          mode: mode,
          intensity: intensity,
          noiseType: resolvedNoise,
          noiseBalance: noiseBalance,
          natureLayer: natureLayer,
          natureBalance: natureBalance,
        );
      } else {
        _updateActiveBedVolumes(
          mode: mode,
          intensity: intensity,
          noiseBalance: noiseBalance,
          natureBalance: natureBalance,
        );
      }
      _applySpatialOrbit(spatialOrbit);
      _applyFilters(
        mode: mode,
        circadian: circadian,
        weatherBrightnessFactor: weatherBrightnessFactor,
      );
      _scheduler.update(
        mode: mode,
        circadian: circadian,
        intensity: intensity,
        cadenceBpmOverride: cadenceBpmOverride,
        spatialOrbit: spatialOrbit,
      );
    }
  }

  void _applySpatialOrbit(bool enabled) {
    if (!_initialized) return;
    if (enabled) {
      if (_droneHandle != null && _soloud.getIsValidVoiceHandle(_droneHandle!)) {
        _soloud.oscillatePan(
          _droneHandle!,
          -0.35,
          0.35,
          const Duration(seconds: 18),
        );
      }
      if (_natureHandle != null &&
          _soloud.getIsValidVoiceHandle(_natureHandle!)) {
        _soloud.oscillatePan(
          _natureHandle!,
          0.35,
          -0.35,
          const Duration(seconds: 22),
        );
      }
    } else {
      for (final h in [_droneHandle, _natureHandle]) {
        if (h != null && _soloud.getIsValidVoiceHandle(h)) {
          _soloud.fadePan(h, 0.0, const Duration(milliseconds: 500));
        }
      }
    }
  }

  @override
  Future<void> triggerWakeRamp({
    required CircadianSnapshot circadian,
    Duration rampDuration = const Duration(seconds: 25),
  }) async {
    if (!_initialized) {
      await initialize();
    }
    _currentMode = AuraMode.relax;
    _currentNoise = ColoredNoiseType.pink;
    _currentNature = NatureLayerType.none;

    _soloud.setGlobalVolume(0.05);
    await _crossfadeBeds(
      mode: AuraMode.relax,
      intensity: 0.75,
      noiseType: ColoredNoiseType.pink,
      noiseBalance: 0.35,
      natureLayer: NatureLayerType.none,
      natureBalance: 0.0,
    );
    _soloud.fadeGlobalVolume(0.88, rampDuration);
    _soloud.filters.biquadResonantFilter.frequency.fadeFilterParameter(
      to: 4200.0,
      time: rampDuration,
    );
    _isPlaying = true;
    _scheduler.start(
      mode: AuraMode.relax,
      circadian: circadian,
      intensity: 0.85,
    );
  }

  @override
  Future<void> pause() async {
    if (!_initialized) return;
    _isPlaying = false;
    _scheduler.stop();

    const fadeDur = Duration(milliseconds: 650);
    for (final h in [_droneHandle, _noiseHandle, _natureHandle]) {
      if (h != null) _soloud.fadeVolume(h, 0.0, fadeDur);
    }
    await Future<void>.delayed(fadeDur);
    if (!_isPlaying) {
      await _stopBeds();
    }
  }

  @override
  Future<void> fadeOutAndPause({
    Duration duration = const Duration(seconds: 6),
  }) async {
    if (!_initialized || !_isPlaying) return;
    _scheduler.stop();
    _soloud.fadeGlobalVolume(0.0, duration);
    await Future<void>.delayed(duration);
    _isPlaying = false;
    await _stopBeds();
    _soloud.setGlobalVolume(1.0);
  }

  @override
  double sampleOutputRms() {
    if (!_initialized || !_isPlaying || _audioData == null) {
      return 0.0;
    }
    try {
      _audioData!.updateSamples();
      final samples = _audioData!.getAudioData();
      double sumSq = 0.0;
      final int len = math.min(256, samples.length);
      for (int i = 0; i < len; i++) {
        final double s = samples[i];
        sumSq += s * s;
      }
      if (len == 0) return 0.0;
      final double rms = math.sqrt(sumSq / len);
      return (rms * 3.4).clamp(0.0, 1.0);
    } catch (_) {
      return 0.0;
    }
  }

  Future<void> _crossfadeBeds({
    required AuraMode mode,
    required double intensity,
    required ColoredNoiseType noiseType,
    required double noiseBalance,
    required NatureLayerType natureLayer,
    required double natureBalance,
  }) async {
    const fadeDur = Duration(milliseconds: 1400);
    final oldDrone = _droneHandle;
    final oldNoise = _noiseHandle;
    final oldNature = _natureHandle;

    final droneSrc = _droneSources[mode];
    final noiseSrc = await _ensureNoiseSource(noiseType);
    final natureSrc = await _ensureNatureSource(natureLayer);

    if (droneSrc != null) {
      final newDrone = _soloud.play(droneSrc, volume: 0.001, looping: true);
      _soloud.setProtectVoice(newDrone, true);
      _soloud.fadeVolume(
        newDrone,
        mode.droneGain * (0.45 + 0.55 * intensity),
        fadeDur,
      );
      _droneHandle = newDrone;
    }

    final newNoise = _soloud.play(noiseSrc, volume: 0.001, looping: true);
    _soloud.setProtectVoice(newNoise, true);
    _soloud.fadeVolume(
      newNoise,
      _computeNoiseVolume(mode, intensity, noiseBalance),
      fadeDur,
    );
    _noiseHandle = newNoise;

    if (natureSrc != null && natureBalance > 0.02) {
      final newNature = _soloud.play(natureSrc, volume: 0.001, looping: true);
      _soloud.setProtectVoice(newNature, true);
      _soloud.fadeVolume(
        newNature,
        _computeNatureVolume(intensity, natureBalance),
        fadeDur,
      );
      _natureHandle = newNature;
    } else {
      _natureHandle = null;
    }

    for (final old in [oldDrone, oldNoise, oldNature]) {
      if (old != null) {
        _soloud.fadeVolume(old, 0.0, fadeDur);
        _soloud.scheduleStop(old, fadeDur);
      }
    }
  }

  void _updateActiveBedVolumes({
    required AuraMode mode,
    required double intensity,
    required double noiseBalance,
    required double natureBalance,
  }) {
    const fadeDur = Duration(milliseconds: 350);
    if (_droneHandle != null && _soloud.getIsValidVoiceHandle(_droneHandle!)) {
      _soloud.fadeVolume(
        _droneHandle!,
        mode.droneGain * (0.45 + 0.55 * intensity),
        fadeDur,
      );
    }
    if (_noiseHandle != null && _soloud.getIsValidVoiceHandle(_noiseHandle!)) {
      _soloud.fadeVolume(
        _noiseHandle!,
        _computeNoiseVolume(mode, intensity, noiseBalance),
        fadeDur,
      );
    }
    if (_natureHandle != null &&
        _soloud.getIsValidVoiceHandle(_natureHandle!)) {
      _soloud.fadeVolume(
        _natureHandle!,
        _computeNatureVolume(intensity, natureBalance),
        fadeDur,
      );
    }
  }

  double _computeNoiseVolume(
    AuraMode mode,
    double intensity,
    double noiseBalance,
  ) {
    return mode.noiseGain * (0.3 + 1.4 * noiseBalance) * (0.45 + 0.55 * intensity);
  }

  double _computeNatureVolume(double intensity, double natureBalance) {
    return 0.42 * natureBalance * (0.45 + 0.55 * intensity);
  }

  void _applyFilters({
    required AuraMode mode,
    required CircadianSnapshot circadian,
    required double weatherBrightnessFactor,
  }) {
    final double cutoff = (mode.baseCutoffHz *
            circadian.brightnessFactor *
            weatherBrightnessFactor)
        .clamp(320.0, 9500.0);
    _soloud.filters.biquadResonantFilter.frequency.fadeFilterParameter(
      to: cutoff,
      time: const Duration(milliseconds: 1200),
    );
    _soloud.filters.freeverbFilter.wet.fadeFilterParameter(
      to: mode.reverbWet,
      time: const Duration(milliseconds: 1200),
    );
  }

  void _triggerChime({
    required int chimeIndex,
    required double volume,
    required double pan,
  }) {
    if (!_initialized || !_isPlaying) return;
    final list = _chimeSources[_currentMode];
    if (list == null || list.isEmpty) return;
    final src = list[chimeIndex.clamp(0, list.length - 1)];
    _soloud.play(src, volume: volume, pan: pan);
  }

  void _triggerPulse({required double volume}) {
    if (!_initialized || !_isPlaying || _pulseSrc == null) return;
    _soloud.play(_pulseSrc!, volume: volume);
  }

  Future<void> _stopBeds() async {
    final handles = [_droneHandle, _noiseHandle, _natureHandle];
    _droneHandle = null;
    _noiseHandle = null;
    _natureHandle = null;
    for (final h in handles) {
      if (h != null) await _soloud.stop(h);
    }
  }

  @override
  Future<void> dispose() async {
    _scheduler.dispose();
    _audioData?.dispose();
    _audioData = null;
    if (_initialized) {
      await _stopBeds();
      await _soloud.disposeAllSources();
      await _soloud.deinitAsync();
      _initialized = false;
    }
  }
}

class _SynthesizedBuffers {
  const _SynthesizedBuffers({
    required this.pinkNoise,
    required this.brownNoise,
    required this.pulse,
    required this.drones,
    required this.chimes,
  });

  final Uint8List pinkNoise;
  final Uint8List brownNoise;
  final Uint8List pulse;
  final Map<AuraMode, Uint8List> drones;
  final Map<AuraMode, List<Uint8List>> chimes;
}

_SynthesizedBuffers _synthesizeCoreBuffers(void _) {
  final drones = <AuraMode, Uint8List>{};
  final chimes = <AuraMode, List<Uint8List>>{};

  for (final mode in AuraMode.values) {
    drones[mode] = ProceduralWavSynth.buildSeamlessPadDroneWav(
      rootHz: mode.rootHz,
    );
    chimes[mode] = mode.pentatonicHz
        .map((hz) => ProceduralWavSynth.buildPentatonicChimeWav(freqHz: hz))
        .toList();
  }

  return _SynthesizedBuffers(
    pinkNoise: ProceduralWavSynth.buildSeamlessPinkNoiseWav(),
    brownNoise: ProceduralWavSynth.buildSeamlessBrownNoiseWav(),
    pulse: ProceduralWavSynth.buildSoftPulseWav(),
    drones: drones,
    chimes: chimes,
  );
}

Uint8List _synthesizeSingleNoise(ColoredNoiseType type) =>
    ProceduralWavSynth.buildColoredNoiseWav(type);

Uint8List _synthesizeSingleNature(NatureLayerType type) =>
    ProceduralWavSynth.buildNatureLayerWav(type);
