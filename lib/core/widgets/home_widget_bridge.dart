import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:home_widget/home_widget.dart';

import '../../engine/sound_mode.dart';

/// Synchronizes Aura's live state to Android AppWidgets & iOS WidgetKit.
class HomeWidgetBridge {
  const HomeWidgetBridge._();

  static const String iOSAppGroupId = 'group.com.aura.mindbodybalance.widgets';

  static Future<void> syncState({
    required AuraMode mode,
    required bool isPlaying,
    required String circadianLabel,
    Duration? timerRemaining,
  }) async {
    if (kIsWeb || (!Platform.isAndroid && !Platform.isIOS)) {
      return;
    }
    try {
      if (Platform.isIOS) {
        await HomeWidget.setAppGroupId(iOSAppGroupId);
      }
      await Future.wait([
        HomeWidget.saveWidgetData<String>('aura_mode', mode.title),
        HomeWidget.saveWidgetData<String>('aura_subtitle', mode.subtitle),
        HomeWidget.saveWidgetData<bool>('aura_playing', isPlaying),
        HomeWidget.saveWidgetData<String>('aura_circadian', circadianLabel),
        HomeWidget.saveWidgetData<String>(
          'aura_timer',
          timerRemaining == null ? '' : _format(timerRemaining),
        ),
      ]);
      await HomeWidget.updateWidget(
        androidName: 'AuraHomeWidgetProvider',
        iOSName: 'AuraWidget',
      );
    } catch (e) {
      debugPrint('HomeWidget sync skipped: $e');
    }
  }

  static String _format(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }
}
