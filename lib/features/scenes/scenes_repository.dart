import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../engine/sound_mode.dart';

class AuraScene {
  const AuraScene({
    required this.id,
    required this.name,
    required this.mode,
    required this.noiseType,
    required this.noiseBalance,
    required this.natureLayer,
    required this.natureBalance,
    required this.intensity,
    required this.spatialOrbit,
    this.isCurated = false,
  });

  final String id;
  final String name;
  final AuraMode mode;
  final ColoredNoiseType noiseType;
  final double noiseBalance;
  final NatureLayerType natureLayer;
  final double natureBalance;
  final double intensity;
  final bool spatialOrbit;
  final bool isCurated;

  String get summary =>
      '${mode.title} • ${noiseType.label}${natureLayer == NatureLayerType.none ? '' : ' + ${natureLayer.label}'}';

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'mode': mode.name,
        'noiseType': noiseType.name,
        'noiseBalance': noiseBalance,
        'natureLayer': natureLayer.name,
        'natureBalance': natureBalance,
        'intensity': intensity,
        'spatialOrbit': spatialOrbit,
      };

  factory AuraScene.fromJson(Map<String, dynamic> json) => AuraScene(
        id: json['id'] as String,
        name: json['name'] as String,
        mode: AuraMode.values.firstWhere(
          (m) => m.name == json['mode'],
          orElse: () => AuraMode.focus,
        ),
        noiseType: ColoredNoiseType.values.firstWhere(
          (n) => n.name == json['noiseType'],
          orElse: () => ColoredNoiseType.pink,
        ),
        noiseBalance: (json['noiseBalance'] as num?)?.toDouble() ?? 0.5,
        natureLayer: NatureLayerType.values.firstWhere(
          (l) => l.name == json['natureLayer'],
          orElse: () => NatureLayerType.none,
        ),
        natureBalance: (json['natureBalance'] as num?)?.toDouble() ?? 0.45,
        intensity: (json['intensity'] as num?)?.toDouble() ?? 0.72,
        spatialOrbit: json['spatialOrbit'] as bool? ?? false,
      );

  static const List<AuraScene> curated = [
    AuraScene(
      id: 'curated_deep_code',
      name: 'Deep Code Sprint',
      mode: AuraMode.focus,
      noiseType: ColoredNoiseType.brown,
      noiseBalance: 0.62,
      natureLayer: NatureLayerType.none,
      natureBalance: 0.0,
      intensity: 0.82,
      spatialOrbit: false,
      isCurated: true,
    ),
    AuraScene(
      id: 'curated_midnight_rain',
      name: 'Midnight Rain',
      mode: AuraMode.sleep,
      noiseType: ColoredNoiseType.brown,
      noiseBalance: 0.55,
      natureLayer: NatureLayerType.rain,
      natureBalance: 0.65,
      intensity: 0.58,
      spatialOrbit: true,
      isCurated: true,
    ),
    AuraScene(
      id: 'curated_sunday_reset',
      name: 'Sunday Reset',
      mode: AuraMode.relax,
      noiseType: ColoredNoiseType.pink,
      noiseBalance: 0.42,
      natureLayer: NatureLayerType.ocean,
      natureBalance: 0.52,
      intensity: 0.64,
      spatialOrbit: true,
      isCurated: true,
    ),
  ];
}

final scenesProvider = NotifierProvider<ScenesController, List<AuraScene>>(
  ScenesController.new,
);

class ScenesController extends Notifier<List<AuraScene>> {
  static const _kScenesKey = 'aura_v2_custom_scenes';

  @override
  List<AuraScene> build() {
    Future.microtask(_load);
    return List<AuraScene>.from(AuraScene.curated);
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_kScenesKey);
      if (raw == null || raw.isEmpty) return;
      final list = (jsonDecode(raw) as List<dynamic>)
          .map((e) => AuraScene.fromJson(e as Map<String, dynamic>))
          .toList();
      state = [...AuraScene.curated, ...list];
    } catch (_) {}
  }

  Future<void> _persistCustom(List<AuraScene> all) async {
    final custom = all.where((s) => !s.isCurated).map((s) => s.toJson()).toList();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kScenesKey, jsonEncode(custom));
  }

  Future<void> saveScene(AuraScene scene) async {
    final updated = [...state, scene];
    state = updated;
    await _persistCustom(updated);
  }

  Future<void> deleteScene(String id) async {
    final updated = state.where((s) => s.isCurated || s.id != id).toList();
    state = updated;
    await _persistCustom(updated);
  }
}
