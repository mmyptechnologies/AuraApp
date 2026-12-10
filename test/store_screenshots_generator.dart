import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:aura/app.dart';
import 'package:aura/core/circadian/circadian_model.dart';
import 'package:aura/core/context/health_biometric_service.dart';
import 'package:aura/core/theme/aura_theme.dart';
import 'package:aura/engine/aura_session_controller.dart';
import 'package:aura/engine/soloud_audio_engine.dart';
import 'package:aura/engine/sound_mode.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _ScreenshotAudioEngine implements AuraAudioEngine {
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
  }) async {}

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
  }) async {}

  @override
  Future<void> triggerWakeRamp({
    required CircadianSnapshot circadian,
    Duration rampDuration = const Duration(seconds: 25),
  }) async {}

  @override
  Future<void> pause() async {}

  @override
  Future<void> fadeOutAndPause({
    Duration duration = const Duration(seconds: 6),
  }) async {}

  @override
  double sampleOutputRms() => 0.42;

  @override
  Future<void> dispose() async {}
}

class _ScreenshotBiometrics implements BiometricReader {
  @override
  Future<int?> readLatestHeartRateBpm() async => 68;
}

Future<void> _loadRealFonts() async {
  const fontsDir = r'C:\flutter\bin\cache\artifacts\material_fonts';

  final roboto = FontLoader('Roboto');
  for (final file in [
    'roboto-light.ttf',
    'roboto-regular.ttf',
    'roboto-medium.ttf',
    'roboto-bold.ttf',
  ]) {
    final bytes = File('$fontsDir\\$file').readAsBytesSync();
    roboto.addFont(Future.value(ByteData.sublistView(bytes)));
  }
  await roboto.load();

  final icons = FontLoader('MaterialIcons');
  final iconBytes =
      File('$fontsDir\\materialicons-regular.otf').readAsBytesSync();
  icons.addFont(Future.value(ByteData.sublistView(iconBytes)));
  await icons.load();
}

Future<void> _captureStoreSet(
  WidgetTester tester, {
  required Size physicalSize,
  required double pixelRatio,
  required String outputDir,
}) async {
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
    const MethodChannel('plugins.flutter.io/path_provider'),
    (call) async => Directory.systemTemp.path,
  );
  tester.view.physicalSize = physicalSize;
  tester.view.devicePixelRatio = pixelRatio;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final now = DateTime.now();
  final dayKey = '${now.year.toString().padLeft(4, '0')}-'
      '${now.month.toString().padLeft(2, '0')}-'
      '${now.day.toString().padLeft(2, '0')}';

  SharedPreferences.setMockInitialValues({
    'aura_onboarding_complete': true,
    'aura_plus_unlocked': true,
    'aura_plus_plan': 'annual',
    'aura_wake_hour': 7,
    'aura_sleep_hour': 23,
    'aura_listening_stats_v1': jsonEncode({
      dayKey: {
        'focus': 8400,
        'sleep': 12600,
        'relax': 5100,
        'study': 3600,
        'recovery': 2400,
        'move': 1800,
      },
    }),
  });

  final captureKey = GlobalKey();
  final fakeEngine = _ScreenshotAudioEngine();
  final fakeBio = _ScreenshotBiometrics();

  Future<void> pumpFrames([int count = 12]) async {
    for (int i = 0; i < count; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  Future<void> saveScreenshot(String filename) async {
    await tester.runAsync(() async {
      final boundary = captureKey.currentContext!.findRenderObject()!
          as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: pixelRatio);
      final byteData =
          await image.toByteData(format: ui.ImageByteFormat.png);
      final outFile = File('$outputDir/$filename');
      outFile.parent.createSync(recursive: true);
      outFile.writeAsBytesSync(byteData!.buffer.asUint8List());
    });
  }

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        audioEngineProvider.overrideWithValue(fakeEngine),
        biometricReaderProvider.overrideWithValue(fakeBio),
      ],
      child: RepaintBoundary(
        key: captureKey,
        child: Theme(
          data: AuraTheme.dark.copyWith(
            textTheme: AuraTheme.dark.textTheme.apply(fontFamily: 'Roboto'),
          ),
          child: DefaultTextStyle(
            style: const TextStyle(fontFamily: 'Roboto'),
            child: const AuraApp(),
          ),
        ),
      ),
    ),
  );
  await pumpFrames(16);

  // Start Focus playback so orb glows and subtitle reads active state
  await tester.tapAt(
    Offset(
      (physicalSize.width / pixelRatio) * 0.5,
      (physicalSize.height / pixelRatio) * 0.44,
    ),
  );
  await pumpFrames(16);
  await saveScreenshot('01_focus_player.png');

  // Open Sound Layers sheet
  await tester.tap(find.text('Pink Noise'));
  await pumpFrames(12);
  await tester.tap(find.text('Rain'));
  await pumpFrames(10);
  await saveScreenshot('02_sound_layers.png');

  // Dismiss sheet via back/pop and open Circadian & Flow Insights
  Navigator.of(tester.element(find.text('Sound Layers & Noise Masking'))).pop();
  await pumpFrames(10);
  await tester.tap(find.byTooltip('Flow Insights'));
  await pumpFrames(12);
  await tester.tap(find.text('Tap to connect Health'));
  await pumpFrames(10);
  await saveScreenshot('03_circadian_insights.png');

  // Dismiss sheet via back/pop and open Smart Alarm
  Navigator.of(tester.element(find.text('Circadian & Flow Insights'))).pop();
  await pumpFrames(10);
  await tester.tap(find.text('Smart Alarm'));
  await pumpFrames(12);
  await saveScreenshot('04_smart_alarm.png');
}

void main() {
  testWidgets('generate Play Store 1080x1920 screenshots', (tester) async {
    await _loadRealFonts();
    await _captureStoreSet(
      tester,
      physicalSize: const Size(1080, 1920),
      pixelRatio: 3.0,
      outputDir: 'store_assets/screenshots',
    );
  });

  testWidgets('generate App Store iPhone 6.7 (1290x2796) screenshots',
      (tester) async {
    await _loadRealFonts();
    await _captureStoreSet(
      tester,
      physicalSize: const Size(1290, 2796),
      pixelRatio: 3.0,
      outputDir: 'store_assets/ios_screenshots/iphone_67',
    );
  });

  testWidgets('generate App Store iPad 13 (2064x2752) screenshots',
      (tester) async {
    await _loadRealFonts();
    await _captureStoreSet(
      tester,
      physicalSize: const Size(2064, 2752),
      pixelRatio: 2.0,
      outputDir: 'store_assets/ios_screenshots/ipad_13',
    );
  });
}
