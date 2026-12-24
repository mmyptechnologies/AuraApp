import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/circadian/circadian_model.dart';
import '../core/circadian/solar_calculator.dart';
import '../core/context/context_adapter.dart';
import '../core/context/health_biometric_service.dart';
import '../core/widgets/home_widget_bridge.dart';
import '../features/insights/session_stats_service.dart';
import '../features/scenes/scenes_repository.dart';
import 'background_audio_handler.dart';
import 'smart_alarm_controller.dart';
import 'soloud_audio_engine.dart';
import 'sound_mode.dart';

class AuraSessionState {
  const AuraSessionState({
    required this.mode,
    required this.noiseType,
    required this.noiseBalance,
    required this.natureLayer,
    required this.natureBalance,
    required this.spatialOrbitEnabled,
    required this.isPlaying,
    required this.isBusy,
    required this.intensity,
    required this.circadian,
    required this.contextInfo,
    required this.smartAlarm,
    required this.weeklyMinutes,
    required this.wakeHour,
    required this.sleepHour,
    required this.onboardingComplete,
    this.heartRateBpm,
    this.timerTotal,
    this.timerRemaining,
  });

  final AuraMode mode;
  final ColoredNoiseType noiseType;
  final double noiseBalance;
  final NatureLayerType natureLayer;
  final double natureBalance;
  final bool spatialOrbitEnabled;
  final bool isPlaying;
  final bool isBusy;
  final double intensity;
  final CircadianSnapshot circadian;
  final ContextSnapshot contextInfo;
  final SmartAlarmConfig smartAlarm;
  final Map<AuraMode, int> weeklyMinutes;
  final int wakeHour;
  final int sleepHour;
  final bool onboardingComplete;
  final int? heartRateBpm;
  final Duration? timerTotal;
  final Duration? timerRemaining;

  bool get hasActiveTimer => timerRemaining != null;

  AuraSessionState copyWith({
    AuraMode? mode,
    ColoredNoiseType? noiseType,
    double? noiseBalance,
    NatureLayerType? natureLayer,
    double? natureBalance,
    bool? spatialOrbitEnabled,
    bool? isPlaying,
    bool? isBusy,
    double? intensity,
    CircadianSnapshot? circadian,
    ContextSnapshot? contextInfo,
    SmartAlarmConfig? smartAlarm,
    Map<AuraMode, int>? weeklyMinutes,
    int? wakeHour,
    int? sleepHour,
    bool? onboardingComplete,
    int? heartRateBpm,
    Duration? timerTotal,
    Duration? timerRemaining,
    bool clearTimer = false,
  }) {
    return AuraSessionState(
      mode: mode ?? this.mode,
      noiseType: noiseType ?? this.noiseType,
      noiseBalance: noiseBalance ?? this.noiseBalance,
      natureLayer: natureLayer ?? this.natureLayer,
      natureBalance: natureBalance ?? this.natureBalance,
      spatialOrbitEnabled: spatialOrbitEnabled ?? this.spatialOrbitEnabled,
      isPlaying: isPlaying ?? this.isPlaying,
      isBusy: isBusy ?? this.isBusy,
      intensity: intensity ?? this.intensity,
      circadian: circadian ?? this.circadian,
      contextInfo: contextInfo ?? this.contextInfo,
      smartAlarm: smartAlarm ?? this.smartAlarm,
      weeklyMinutes: weeklyMinutes ?? this.weeklyMinutes,
      wakeHour: wakeHour ?? this.wakeHour,
      sleepHour: sleepHour ?? this.sleepHour,
      onboardingComplete: onboardingComplete ?? this.onboardingComplete,
      heartRateBpm: heartRateBpm ?? this.heartRateBpm,
      timerTotal: clearTimer ? null : (timerTotal ?? this.timerTotal),
      timerRemaining:
          clearTimer ? null : (timerRemaining ?? this.timerRemaining),
    );
  }
}

final audioEngineProvider = Provider<AuraAudioEngine>((ref) {
  final engine = SoLoudAuraAudioEngine();
  ref.onDispose(() => engine.dispose());
  return engine;
});

final contextAdapterProvider = Provider<ContextAdapterService>((ref) {
  final svc = ContextAdapterService();
  ref.onDispose(() => svc.dispose());
  return svc;
});

final biometricReaderProvider = Provider<BiometricReader>((ref) {
  return HealthBiometricService();
});

final auraSessionProvider =
    NotifierProvider<AuraSessionController, AuraSessionState>(
  AuraSessionController.new,
);

class AuraSessionController extends Notifier<AuraSessionState> {
  static const _kOnboardingKey = 'aura_onboarding_complete';
  static const _kWakeHourKey = 'aura_wake_hour';
  static const _kSleepHourKey = 'aura_sleep_hour';
  static const _kLastModeKey = 'aura_last_mode';
  static const _kAlarmEnabledKey = 'aura_alarm_enabled';
  static const _kAlarmHourKey = 'aura_alarm_hour';
  static const _kAlarmMinuteKey = 'aura_alarm_minute';
  static const _kAlarmRampKey = 'aura_alarm_ramp_mins';
  static const _kSpatialOrbitKey = 'aura_spatial_orbit';

  late AuraAudioEngine _engine;
  late ContextAdapterService _contextService;
  late BiometricReader _biometrics;
  final SessionStatsService _statsService = SessionStatsService();
  AuraBackgroundAudioHandler? _bgHandler;
  Timer? _circadianTicker;
  Timer? _countdownTicker;
  bool _prefsLoaded = false;

  @override
  AuraSessionState build() {
    _engine = ref.watch(audioEngineProvider);
    _contextService = ref.watch(contextAdapterProvider);
    _biometrics = ref.watch(biometricReaderProvider);

    ref.onDispose(() {
      _circadianTicker?.cancel();
      _countdownTicker?.cancel();
    });

    final now = DateTime.now();
    final initialCircadian = const CircadianModel().evaluate(now);
    final initialContext = ContextSnapshot(
      weatherMood: WeatherMood.partlyCloudy,
      daylightFactor: SolarCalculator.daylightFactor(now),
      cadenceTrackingEnabled: false,
      weatherSyncEnabled: false,
    );

    unawaited(_bootstrap());

    return AuraSessionState(
      mode: AuraMode.focus,
      noiseType: AuraMode.focus.defaultNoise,
      noiseBalance: 0.5,
      natureLayer: NatureLayerType.none,
      natureBalance: 0.45,
      spatialOrbitEnabled: false,
      isPlaying: false,
      isBusy: false,
      intensity: 0.75,
      circadian: initialCircadian,
      contextInfo: initialContext,
      smartAlarm: const SmartAlarmConfig(
        enabled: false,
        wakeHour: 7,
        wakeMinute: 0,
        rampWindowMinutes: 10,
      ),
      weeklyMinutes: {for (final m in AuraMode.values) m: 0},
      wakeHour: 7,
      sleepHour: 23,
      onboardingComplete: false,
    );
  }

  Future<void> _bootstrap() async {
    if (!_prefsLoaded) {
      _prefsLoaded = true;
      try {
        final prefs = await SharedPreferences.getInstance();
        final done = prefs.getBool(_kOnboardingKey) ?? false;
        final wake = prefs.getInt(_kWakeHourKey) ?? 7;
        final sleep = prefs.getInt(_kSleepHourKey) ?? 23;
        final modeName = prefs.getString(_kLastModeKey);
        final mode = AuraMode.values.firstWhere(
          (m) => m.name == modeName,
          orElse: () => AuraMode.focus,
        );
        final alarm = SmartAlarmConfig(
          enabled: prefs.getBool(_kAlarmEnabledKey) ?? false,
          wakeHour: prefs.getInt(_kAlarmHourKey) ?? wake,
          wakeMinute: prefs.getInt(_kAlarmMinuteKey) ?? 0,
          rampWindowMinutes: prefs.getInt(_kAlarmRampKey) ?? 10,
        );
        final spatial = prefs.getBool(_kSpatialOrbitKey) ?? false;
        final weekly = await _statsService.loadWeeklyMinutes();
        final circadian =
            CircadianModel(wakeHour: wake, sleepHour: sleep).evaluate(DateTime.now());
        state = state.copyWith(
          onboardingComplete: done,
          wakeHour: wake,
          sleepHour: sleep,
          mode: mode,
          noiseType: mode.defaultNoise,
          spatialOrbitEnabled: spatial,
          circadian: circadian,
          smartAlarm: alarm,
          weeklyMinutes: weekly,
        );
      } catch (_) {}
    }

    _bgHandler ??= await AuraBackgroundAudioHandler.initSafe(
      onRemotePlay: () => setPlaying(true),
      onRemotePause: () => setPlaying(false),
      onRemoteStop: () => setPlaying(false),
      onRemoteSkipNext: () => cycleMode(1),
      onRemoteSkipPrevious: () => cycleMode(-1),
    );
    _syncPlatformSurfaces();

    _circadianTicker ??= Timer.periodic(
      const Duration(seconds: 20),
      (_) => _onPeriodicTick(),
    );
  }

  Future<void> completeOnboarding({
    required AuraMode preferredMode,
    required int wakeHour,
    required int sleepHour,
  }) async {
    final circadian = CircadianModel(wakeHour: wakeHour, sleepHour: sleepHour)
        .evaluate(DateTime.now());
    state = state.copyWith(
      onboardingComplete: true,
      mode: preferredMode,
      noiseType: preferredMode.defaultNoise,
      wakeHour: wakeHour,
      sleepHour: sleepHour,
      smartAlarm: state.smartAlarm.copyWith(wakeHour: wakeHour),
      circadian: circadian,
    );
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kOnboardingKey, true);
      await prefs.setInt(_kWakeHourKey, wakeHour);
      await prefs.setInt(_kSleepHourKey, sleepHour);
      await prefs.setString(_kLastModeKey, preferredMode.name);
    } catch (_) {}

    await setPlaying(true);
  }

  Future<void> selectMode(AuraMode mode) async {
    if (state.mode == mode && state.isPlaying) return;
    state = state.copyWith(
      mode: mode,
      noiseType: mode.defaultNoise,
    );
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kLastModeKey, mode.name);
    } catch (_) {}

    if (mode == AuraMode.move && state.contextInfo.cadenceTrackingEnabled) {
      _startCadenceMonitor();
    } else if (mode != AuraMode.move) {
      _contextService.stopCadenceStream();
    }

    if (state.isPlaying) {
      await _pushAudioParams();
    }
    _syncPlatformSurfaces();
  }

  Future<void> cycleMode(int delta) async {
    const modes = AuraMode.values;
    final nextIndex = (state.mode.index + delta) % modes.length;
    await selectMode(modes[nextIndex < 0 ? modes.length - 1 : nextIndex]);
  }

  Future<void> togglePlayback() => setPlaying(!state.isPlaying);

  Future<void> setPlaying(bool play) async {
    if (state.isBusy || state.isPlaying == play) return;
    state = state.copyWith(isBusy: true);
    try {
      if (play) {
        await _engine.play(
          mode: state.mode,
          circadian: state.circadian,
          intensity: state.intensity,
          noiseType: state.noiseType,
          noiseBalance: state.noiseBalance,
          natureLayer: state.natureLayer,
          natureBalance: state.natureBalance,
          weatherBrightnessFactor: state.contextInfo.weatherMood.brightnessFactor,
          cadenceBpmOverride: _resolvedBpmOverride(),
          spatialOrbit: state.spatialOrbitEnabled,
        );
        state = state.copyWith(isPlaying: true, isBusy: false);
      } else {
        await _engine.pause();
        state = state.copyWith(isPlaying: false, isBusy: false);
      }
    } catch (e) {
      debugPrint('Playback toggle error: $e');
      state = state.copyWith(isPlaying: false, isBusy: false);
    }
    _syncPlatformSurfaces();
  }

  Future<void> setIntensity(double value) async {
    final clamped = value.clamp(0.15, 1.0);
    state = state.copyWith(intensity: clamped);
    if (state.isPlaying) await _pushAudioParams();
  }

  Future<void> setNoiseLayer(ColoredNoiseType type) async {
    state = state.copyWith(noiseType: type);
    if (state.isPlaying) await _pushAudioParams();
  }

  Future<void> setNoiseBalance(double value) async {
    state = state.copyWith(noiseBalance: value.clamp(0.0, 1.0));
    if (state.isPlaying) await _pushAudioParams();
  }

  Future<void> setNatureLayer(NatureLayerType layer) async {
    state = state.copyWith(natureLayer: layer);
    if (state.isPlaying) await _pushAudioParams();
  }

  Future<void> setNatureBalance(double value) async {
    state = state.copyWith(natureBalance: value.clamp(0.0, 1.0));
    if (state.isPlaying) await _pushAudioParams();
  }

  Future<void> setSpatialOrbit(bool enabled) async {
    state = state.copyWith(spatialOrbitEnabled: enabled);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kSpatialOrbitKey, enabled);
    } catch (_) {}
    if (state.isPlaying) await _pushAudioParams();
  }

  Future<void> applyScene(AuraScene scene) async {
    state = state.copyWith(
      mode: scene.mode,
      noiseType: scene.noiseType,
      noiseBalance: scene.noiseBalance.clamp(0.0, 1.0),
      natureLayer: scene.natureLayer,
      natureBalance: scene.natureBalance.clamp(0.0, 1.0),
      intensity: scene.intensity.clamp(0.15, 1.0),
      spatialOrbitEnabled: scene.spatialOrbit,
      isPlaying: true,
    );
    await _engine.play(
      mode: state.mode,
      circadian: state.circadian,
      intensity: state.intensity,
      noiseType: state.noiseType,
      noiseBalance: state.noiseBalance,
      natureLayer: state.natureLayer,
      natureBalance: state.natureBalance,
      weatherBrightnessFactor: state.contextInfo.weatherMood.brightnessFactor,
      spatialOrbit: state.spatialOrbitEnabled,
    );
    _syncPlatformSurfaces();
  }

  Future<int?> syncBiometrics() async {
    final hr = await _biometrics.readLatestHeartRateBpm();
    if (hr != null) {
      state = state.copyWith(heartRateBpm: hr);
      if (state.isPlaying) await _pushAudioParams();
    }
    return hr;
  }

  Future<void> updateSmartAlarm(SmartAlarmConfig config) async {
    state = state.copyWith(smartAlarm: config);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kAlarmEnabledKey, config.enabled);
      await prefs.setInt(_kAlarmHourKey, config.wakeHour);
      await prefs.setInt(_kAlarmMinuteKey, config.wakeMinute);
      await prefs.setInt(_kAlarmRampKey, config.rampWindowMinutes);
    } catch (_) {}
  }

  Future<void> previewWakeRamp() async {
    state = state.copyWith(mode: AuraMode.relax, isPlaying: true);
    await _engine.triggerWakeRamp(
      circadian: state.circadian,
      rampDuration: const Duration(seconds: 12),
    );
    _syncPlatformSurfaces();
  }

  void setCadenceTracking(bool enabled) {
    state = state.copyWith(
      contextInfo: state.contextInfo.copyWith(
        cadenceTrackingEnabled: enabled,
        clearCadence: !enabled,
      ),
    );
    if (enabled && state.mode == AuraMode.move) {
      _startCadenceMonitor();
    } else {
      _contextService.stopCadenceStream();
    }
  }

  void _startCadenceMonitor() {
    _contextService.startCadenceStream((bpm) {
      state = state.copyWith(
        contextInfo: state.contextInfo.copyWith(
          detectedCadenceBpm: bpm,
          clearCadence: bpm == null,
        ),
      );
      if (state.isPlaying && state.mode == AuraMode.move) {
        unawaited(_pushAudioParams());
      }
    });
  }

  Future<WeatherMood> refreshWeather({
    double latitude = 37.7749,
    double longitude = -122.4194,
  }) async {
    final res = await _contextService.fetchWeather(
      latitude: latitude,
      longitude: longitude,
    );
    state = state.copyWith(
      contextInfo: state.contextInfo.copyWith(
        weatherSyncEnabled: true,
        weatherMood: res.mood,
        temperatureCelsius: res.tempC,
        daylightFactor: SolarCalculator.daylightFactor(
          DateTime.now(),
          latitude: latitude,
          longitude: longitude,
        ),
      ),
    );
    if (state.isPlaying) await _pushAudioParams();
    return res.mood;
  }

  void startTimer(Duration duration) {
    _countdownTicker?.cancel();
    state = state.copyWith(
      timerTotal: duration,
      timerRemaining: duration,
    );
    if (!state.isPlaying) {
      unawaited(setPlaying(true));
    }
    _countdownTicker = Timer.periodic(const Duration(seconds: 1), (_) {
      final remaining = state.timerRemaining;
      if (remaining == null) {
        _countdownTicker?.cancel();
        return;
      }
      if (remaining <= const Duration(seconds: 1)) {
        _countdownTicker?.cancel();
        state = state.copyWith(clearTimer: true);
        unawaited(_finishTimerGracefully());
      } else {
        state = state.copyWith(
          timerRemaining: remaining - const Duration(seconds: 1),
        );
      }
    });
    _syncPlatformSurfaces();
  }

  void cancelTimer() {
    _countdownTicker?.cancel();
    state = state.copyWith(clearTimer: true);
    _syncPlatformSurfaces();
  }

  Future<void> _finishTimerGracefully() async {
    await _engine.fadeOutAndPause(duration: const Duration(seconds: 6));
    state = state.copyWith(isPlaying: false, clearTimer: true);
    _syncPlatformSurfaces();
  }

  double? _resolvedBpmOverride() {
    if (state.mode == AuraMode.move &&
        state.contextInfo.detectedCadenceBpm != null) {
      return state.contextInfo.detectedCadenceBpm;
    }
    if (state.heartRateBpm != null && state.mode.baseBpm > 0) {
      return state.mode.baseBpm *
          state.circadian.bpmFactor *
          HealthBiometricService.hrPacingFactor(state.heartRateBpm);
    }
    return null;
  }

  Future<void> _pushAudioParams() {
    return _engine.updateParameters(
      mode: state.mode,
      circadian: state.circadian,
      intensity: state.intensity,
      noiseType: state.noiseType,
      noiseBalance: state.noiseBalance,
      natureLayer: state.natureLayer,
      natureBalance: state.natureBalance,
      weatherBrightnessFactor: state.contextInfo.weatherMood.brightnessFactor,
      cadenceBpmOverride: _resolvedBpmOverride(),
      spatialOrbit: state.spatialOrbitEnabled,
    );
  }

  void _onPeriodicTick() {
    final now = DateTime.now();
    final next = CircadianModel(
      wakeHour: state.wakeHour,
      sleepHour: state.sleepHour,
    ).evaluate(now);

    if (state.isPlaying) {
      unawaited(_recordListeningTick());
    }

    state = state.copyWith(
      circadian: next,
      contextInfo: state.contextInfo.copyWith(
        daylightFactor: SolarCalculator.daylightFactor(now),
      ),
    );

    if (state.smartAlarm.shouldTriggerRamp(now)) {
      state = state.copyWith(
        smartAlarm: state.smartAlarm.copyWith(
          lastTriggeredDayKey: SmartAlarmConfig.dayKey(now),
        ),
        mode: AuraMode.relax,
        isPlaying: true,
      );
      unawaited(
        _engine.triggerWakeRamp(
          circadian: next,
          rampDuration: Duration(
            minutes: state.smartAlarm.rampWindowMinutes,
          ),
        ),
      );
    } else if (state.isPlaying) {
      unawaited(_pushAudioParams());
    }
    _syncPlatformSurfaces();
  }

  Future<void> _recordListeningTick() async {
    await _statsService.recordSeconds(state.mode, 20);
    final updated = await _statsService.loadWeeklyMinutes();
    state = state.copyWith(weeklyMinutes: updated);
  }

  void _syncPlatformSurfaces() {
    _bgHandler?.syncState(
      mode: state.mode,
      isPlaying: state.isPlaying,
      circadianLabel: state.circadian.phase.label,
    );
    unawaited(
      HomeWidgetBridge.syncState(
        mode: state.mode,
        isPlaying: state.isPlaying,
        circadianLabel: state.circadian.phase.label,
        timerRemaining: state.timerRemaining,
      ),
    );
  }

  double sampleAudioRms() => _engine.sampleOutputRms();
}
