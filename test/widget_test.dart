import 'dart:typed_data';

import 'package:aura/app.dart';
import 'package:aura/core/circadian/circadian_model.dart';
import 'package:aura/core/circadian/solar_calculator.dart';
import 'package:aura/core/context/health_biometric_service.dart';
import 'package:aura/engine/aura_session_controller.dart';
import 'package:aura/engine/procedural_wav_synth.dart';
import 'package:aura/engine/smart_alarm_controller.dart';
import 'package:aura/engine/soloud_audio_engine.dart';
import 'package:aura/engine/sound_mode.dart';
import 'package:aura/features/insights/session_stats_service.dart';
import 'package:aura/features/paywall/entitlement_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeAudioEngine implements AuraAudioEngine {
  bool playing = false;
  AuraMode? lastMode;
  ColoredNoiseType? lastNoise;
  NatureLayerType? lastNature;
  double lastIntensity = 0;
  bool lastSpatialOrbit = false;
  double? lastCadenceBpm;
  bool wakeRampTriggered = false;

  @override
  Future<void> initialize() async {}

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
    playing = true;
    lastMode = mode;
    lastNoise = noiseType;
    lastNature = natureLayer;
    lastIntensity = intensity;
    lastCadenceBpm = cadenceBpmOverride;
    lastSpatialOrbit = spatialOrbit;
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
    lastMode = mode;
    lastNoise = noiseType;
    lastNature = natureLayer;
    lastIntensity = intensity;
    lastCadenceBpm = cadenceBpmOverride;
    lastSpatialOrbit = spatialOrbit;
  }

  @override
  Future<void> triggerWakeRamp({
    required CircadianSnapshot circadian,
    Duration rampDuration = const Duration(seconds: 25),
  }) async {
    playing = true;
    wakeRampTriggered = true;
  }

  @override
  Future<void> pause() async {
    playing = false;
  }

  @override
  Future<void> fadeOutAndPause({
    Duration duration = const Duration(seconds: 6),
  }) async {
    playing = false;
  }

  @override
  double sampleOutputRms() => playing ? 0.35 : 0.0;

  @override
  Future<void> dispose() async {}
}

class _FakeBiometricReader implements BiometricReader {
  @override
  Future<int?> readLatestHeartRateBpm() async => 74;
}

class _FakeBillingGateway implements BillingGateway {
  @override
  Future<Map<AuraPlan, LocalizedPlanOffer>> fetchOffers() async => const {
        AuraPlan.monthly: LocalizedPlanOffer(
          plan: AuraPlan.monthly,
          priceString: '₹499',
        ),
        AuraPlan.annual: LocalizedPlanOffer(
          plan: AuraPlan.annual,
          priceString: '₹2,999',
          hasFreeTrial: true,
          trialDays: 7,
        ),
        AuraPlan.lifetime: LocalizedPlanOffer(
          plan: AuraPlan.lifetime,
          priceString: '₹7,999',
        ),
      };

  @override
  Future<bool> purchase(AuraPlan plan) async => true;

  @override
  Future<AuraPlan?> restore() async => null;
}

void main() {
  group('CircadianModel & SolarCalculator', () {
    const model = CircadianModel(wakeHour: 7, sleepHour: 23);

    test('classifies morning, afternoon dip, evening, and night accurately', () {
      expect(model.evaluate(DateTime(2026, 5, 1, 8, 0)).phase,
          CircadianPhase.dawnRamp);
      expect(model.evaluate(DateTime(2026, 5, 1, 14, 30)).phase,
          CircadianPhase.afternoonDip);
      expect(model.evaluate(DateTime(2026, 5, 1, 21, 30)).phase,
          CircadianPhase.eveningWindDown);

      final night = model.evaluate(DateTime(2026, 5, 1, 2, 0));
      expect(night.phase, CircadianPhase.deepNight);
      expect(night.energyIndex, lessThan(0.35));
    });

    test('keeps modulation factors within safe acoustic bounds', () {
      for (int h = 0; h < 24; h++) {
        final snap = model.evaluate(DateTime(2026, 5, 1, h, 15));
        expect(snap.energyIndex, inInclusiveRange(0.05, 1.0));
        expect(snap.ultradianPhase, inInclusiveRange(0.0, 1.0));
        expect(snap.bpmFactor, inInclusiveRange(0.85, 1.15));
        expect(snap.brightnessFactor, inInclusiveRange(0.50, 1.20));
        expect(snap.densityFactor, inInclusiveRange(0.45, 1.15));
      }
    });

    test('computes daylight factor and WMO weather moods', () {
      final noon = SolarCalculator.daylightFactor(DateTime(2026, 6, 21, 12, 30));
      final midnight =
          SolarCalculator.daylightFactor(DateTime(2026, 6, 21, 1, 0));
      expect(noon, greaterThan(0.8));
      expect(midnight, equals(0.0));

      expect(SolarCalculator.moodFromWmoCode(0), WeatherMood.clear);
      expect(SolarCalculator.moodFromWmoCode(3), WeatherMood.overcast);
      expect(SolarCalculator.moodFromWmoCode(61), WeatherMood.rain);
      expect(SolarCalculator.moodFromWmoCode(95), WeatherMood.storm);
    });
  });

  group('SmartAlarmConfig, Biometrics & SessionStatsService', () {
    test('triggers inside ramp window once per day', () {
      const alarm = SmartAlarmConfig(
        enabled: true,
        wakeHour: 7,
        wakeMinute: 0,
        rampWindowMinutes: 10,
      );

      expect(alarm.shouldTriggerRamp(DateTime(2026, 5, 1, 6, 45)), isFalse);
      expect(alarm.shouldTriggerRamp(DateTime(2026, 5, 1, 6, 52)), isTrue);
      expect(alarm.shouldTriggerRamp(DateTime(2026, 5, 1, 7, 5)), isFalse);

      final triggered = alarm.copyWith(
        lastTriggeredDayKey: SmartAlarmConfig.dayKey(DateTime(2026, 5, 1)),
      );
      expect(triggered.shouldTriggerRamp(DateTime(2026, 5, 1, 6, 55)), isFalse);
      expect(triggered.shouldTriggerRamp(DateTime(2026, 5, 2, 6, 55)), isTrue);
    });

    test('computes calm heart-rate pacing and records weekly minutes', () async {
      expect(HealthBiometricService.hrPacingFactor(null), 1.0);
      expect(HealthBiometricService.hrPacingFactor(72), 1.0);
      expect(HealthBiometricService.hrPacingFactor(110), lessThan(0.95));

      SharedPreferences.setMockInitialValues({});
      final stats = SessionStatsService();
      await stats.recordSeconds(AuraMode.focus, 180);
      await stats.recordSeconds(AuraMode.sleep, 120);
      final weekly = await stats.loadWeeklyMinutes();
      expect(weekly[AuraMode.focus], 3);
      expect(weekly[AuraMode.sleep], 2);
    });
  });

  group('ProceduralWavSynth', () {
    void expectValidStereoWav(Uint8List bytes) {
      expect(bytes.length, greaterThan(44));
      expect(String.fromCharCodes(bytes.sublist(0, 4)), 'RIFF');
      expect(String.fromCharCodes(bytes.sublist(8, 12)), 'WAVE');
      expect(String.fromCharCodes(bytes.sublist(12, 16)), 'fmt ');
      expect(String.fromCharCodes(bytes.sublist(36, 40)), 'data');
    }

    test('synthesizes all 6 colored noises and 3 nature layers', () {
      for (final noise in ColoredNoiseType.values) {
        expectValidStereoWav(
          ProceduralWavSynth.buildColoredNoiseWav(noise, durationSeconds: 0.25),
        );
      }
      for (final nature in NatureLayerType.values) {
        if (nature == NatureLayerType.none) continue;
        expectValidStereoWav(
          ProceduralWavSynth.buildNatureLayerWav(nature, durationSeconds: 0.25),
        );
      }
      expectValidStereoWav(
        ProceduralWavSynth.buildSeamlessPadDroneWav(
          rootHz: 130.81,
          durationSeconds: 0.25,
        ),
      );
      expectValidStereoWav(
        ProceduralWavSynth.buildPentatonicChimeWav(
          freqHz: 261.63,
          durationSeconds: 0.25,
        ),
      );
      expectValidStereoWav(ProceduralWavSynth.buildSoftPulseWav());
    });
  });

  group('AuraApp Milestone 2 & 3 Flows', () {
    Future<void> pumpFrames(WidgetTester tester, {int count = 16}) async {
      for (int i = 0; i < count; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    testWidgets(
        'onboarding, soft paywall, sound layers, insights, biometrics & spatial orbit',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final fakeEngine = _FakeAudioEngine();
      final fakeBio = _FakeBiometricReader();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            audioEngineProvider.overrideWithValue(fakeEngine),
            biometricReaderProvider.overrideWithValue(fakeBio),
            billingConfiguredProvider.overrideWithValue(true),
            billingGatewayProvider.overrideWithValue(_FakeBillingGateway()),
          ],
          child: const AuraApp(),
        ),
      );
      await pumpFrames(tester, count: 4);

      await tester.tap(find.text('Begin'));
      await pumpFrames(tester);
      await tester.tap(find.text('Tune My Aura'));
      await pumpFrames(tester);
      await tester.tap(find.text('Enter Soundscape'));
      await pumpFrames(tester);

      expect(fakeEngine.playing, isTrue);
      expect(fakeEngine.lastMode, AuraMode.focus);

      // Tapping locked Study mode opens soft paywall with localized prices & terms
      await tester.tap(find.text('Study'));
      await pumpFrames(tester);
      expect(find.text('Unlock Study Mode'), findsOneWidget);
      expect(find.text('₹2,999 / yr'), findsOneWidget);
      expect(
        find.textContaining('Automatically renews yearly', findRichText: false),
        findsOneWidget,
      );
      await tester.tap(find.byTooltip('Close paywall'));
      await pumpFrames(tester);
      expect(fakeEngine.lastMode, AuraMode.focus);

      // Open paywall via PLUS pill, verify Restore feedback & activate trial
      await tester.tap(find.text('PLUS'));
      await pumpFrames(tester);
      await tester.tap(find.text('Restore Purchases'));
      await pumpFrames(tester, count: 6);
      expect(
        find.text('No active Aura Plus subscription found for this account.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Start 7-Day Free Trial'));
      await pumpFrames(tester, count: 10);

      // Now Study mode & Sound Layers & Smart Alarm are unlocked
      await tester.tap(find.text('Study'));
      await pumpFrames(tester, count: 8);
      expect(fakeEngine.lastMode, AuraMode.study);

      // Sound Layers sheet: switch noise to White and nature to Rain
      await tester.tap(find.text('Grey Noise'));
      await pumpFrames(tester, count: 10);
      await tester.tap(find.text('White'));
      await pumpFrames(tester, count: 6);
      await tester.tap(find.text('Rain'));
      await pumpFrames(tester, count: 6);
      expect(fakeEngine.lastNoise, ColoredNoiseType.white);
      expect(fakeEngine.lastNature, NatureLayerType.rain);

      await tester.tapAt(const Offset(20, 20));
      await pumpFrames(tester, count: 8);

      // Flow Insights sheet: sync Health heart rate & toggle Spatial Orbit
      await tester.tap(find.byTooltip('Flow Insights'));
      await pumpFrames(tester, count: 10);
      expect(find.text('Circadian & Flow Insights'), findsOneWidget);
      await tester.tap(find.text('Tap to connect Health'));
      await pumpFrames(tester, count: 8);
      expect(find.text('74 BPM'), findsOneWidget);

      await tester.ensureVisible(find.text('Spatial Orbit Audio'));
      await pumpFrames(tester, count: 4);
      await tester.tap(find.text('Spatial Orbit Audio'));
      await pumpFrames(tester, count: 8);
      expect(fakeEngine.lastSpatialOrbit, isTrue);

      await tester.tapAt(const Offset(20, 20));
      await pumpFrames(tester, count: 8);

      // Smart Alarm sheet: preview gentle wake ramp
      await tester.tap(find.text('Smart Alarm'));
      await pumpFrames(tester, count: 10);
      await tester.tap(find.text('Preview Gentle Wake Ramp'));
      await pumpFrames(tester, count: 8);
      expect(fakeEngine.wakeRampTriggered, isTrue);

      // Session timer
      await tester.tap(find.byTooltip('Session Timer'));
      await pumpFrames(tester, count: 8);
      await tester.tap(find.text('25 min'));
      await pumpFrames(tester, count: 8);
      expect(find.text('25:00'), findsOneWidget);
    });

    testWidgets(
        'v2.0 account auth, breathing pacer, scenes & mood check-in flows',
        (tester) async {
      SharedPreferences.setMockInitialValues({
        'aura_onboarding_complete': true,
      });
      final fakeEngine = _FakeAudioEngine();
      final fakeBio = _FakeBiometricReader();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            audioEngineProvider.overrideWithValue(fakeEngine),
            biometricReaderProvider.overrideWithValue(fakeBio),
          ],
          child: const AuraApp(),
        ),
      );
      await pumpFrames(tester, count: 10);

      // Account Profile sheet opens cleanly
      await tester.tap(find.byTooltip('Account Profile'));
      await pumpFrames(tester, count: 10);
      expect(find.text('Sign In / Create Account'), findsOneWidget);
      await tester.tapAt(const Offset(20, 20));
      await pumpFrames(tester, count: 8);

      // Breathing Pacer sheet
      await tester.tap(find.text('Breathe'));
      await pumpFrames(tester, count: 10);
      expect(find.text('Guided Breathing Pacer'), findsOneWidget);
      expect(find.text('Box 4-4-4-4'), findsOneWidget);
      await tester.tapAt(const Offset(20, 20));
      await pumpFrames(tester, count: 8);

      // Soundscape Scenes sheet: apply curated Midnight Rain scene
      await tester.tap(find.text('Scenes'));
      await pumpFrames(tester, count: 10);
      expect(find.text('Soundscape Scenes'), findsOneWidget);
      await tester.tap(find.text('Midnight Rain'));
      await pumpFrames(tester, count: 10);
      expect(fakeEngine.lastMode, AuraMode.sleep);
      expect(fakeEngine.lastNature, NatureLayerType.rain);

      // Mood Check-In sheet
      await tester.tap(find.text('Check-In'));
      await pumpFrames(tester, count: 10);
      expect(find.text('State Check-In'), findsOneWidget);
      await tester.tap(find.text('Log Check-In'));
      await pumpFrames(tester, count: 8);
      expect(find.text('Logged check-in: Calm'), findsOneWidget);
    });
  });
}
