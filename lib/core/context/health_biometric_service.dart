import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:health/health.dart';

abstract class BiometricReader {
  Future<int?> readLatestHeartRateBpm();
}

/// Reads optional heart-rate biometrics from Apple HealthKit (iOS) and
/// Google Health Connect (Android), returning null gracefully on unsupported
/// environments or denied permissions.
class HealthBiometricService implements BiometricReader {
  HealthBiometricService({Health? health}) : _health = health ?? Health();

  final Health _health;
  bool _configured = false;

  @override
  Future<int?> readLatestHeartRateBpm() async {
    if (kIsWeb || (!Platform.isIOS && !Platform.isAndroid)) {
      return null;
    }

    try {
      if (!_configured) {
        await _health.configure();
        _configured = true;
      }

      const types = [HealthDataType.HEART_RATE];
      final bool granted = await _health.requestAuthorization(
        types,
        permissions: const [HealthDataAccess.READ],
      );
      if (!granted) return null;

      final now = DateTime.now();
      final points = await _health.getHealthDataFromTypes(
        types: types,
        startTime: now.subtract(const Duration(hours: 12)),
        endTime: now,
      );
      if (points.isEmpty) return null;

      points.sort((a, b) => b.dateTo.compareTo(a.dateTo));
      final val = points.first.value;
      if (val is NumericHealthValue) {
        return val.numericValue.round().clamp(40, 200);
      }
      return null;
    } catch (e) {
      debugPrint('Health heart rate read skipped: $e');
      return null;
    }
  }

  /// Gentle pacing multiplier that softens Focus/Relax pulse when HR is elevated.
  static double hrPacingFactor(int? hrBpm) {
    if (hrBpm == null) return 1.0;
    if (hrBpm <= 65) return 0.96;
    if (hrBpm <= 85) return 1.0;
    // Gently pull tempo down slightly above 90 BPM to calm autonomic arousal
    return (1.0 - ((hrBpm - 85) * 0.003)).clamp(0.88, 1.0);
  }
}
