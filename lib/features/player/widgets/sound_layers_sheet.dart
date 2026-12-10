import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/aura_colors.dart';
import '../../../engine/sound_mode.dart';

class SoundLayersSheet extends StatelessWidget {
  const SoundLayersSheet({
    super.key,
    required this.mode,
    required this.selectedNoise,
    required this.noiseBalance,
    required this.selectedNature,
    required this.natureBalance,
    required this.isAuraPlus,
    required this.onSelectNoise,
    required this.onNoiseBalanceChanged,
    required this.onSelectNature,
    required this.onNatureBalanceChanged,
    required this.onRequestPlus,
  });

  final AuraMode mode;
  final ColoredNoiseType selectedNoise;
  final double noiseBalance;
  final NatureLayerType selectedNature;
  final double natureBalance;
  final bool isAuraPlus;
  final ValueChanged<ColoredNoiseType> onSelectNoise;
  final ValueChanged<double> onNoiseBalanceChanged;
  final ValueChanged<NatureLayerType> onSelectNature;
  final ValueChanged<double> onNatureBalanceChanged;
  final ValueChanged<String> onRequestPlus;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 28),
      decoration: BoxDecoration(
        color: AuraColors.cosmicDeep,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(
          top: BorderSide(color: mode.palette.accent.withValues(alpha: 0.25)),
        ),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 38,
                height: 4,
                margin: const EdgeInsets.only(bottom: 18),
                decoration: BoxDecoration(
                  color: AuraColors.textMuted,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Text(
              'Sound Layers & Noise Masking',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 6),
            Text(
              'Shape the noise color & organic elements layered under ${mode.title}.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 20),
            const Text(
              'COLORED NOISE',
              style: TextStyle(
                fontSize: 11,
                letterSpacing: 1.8,
                color: AuraColors.textMuted,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: ColoredNoiseType.values.map((noise) {
                final active = noise == selectedNoise;
                final locked = noise.isPremium && !isAuraPlus;
                return ChoiceChip(
                  selected: active,
                  backgroundColor: AuraColors.surfaceGlass,
                  selectedColor: mode.palette.accent.withValues(alpha: 0.25),
                  side: BorderSide(
                    color: active
                        ? mode.palette.accent
                        : AuraColors.surfaceBorder,
                  ),
                  label: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(noise.label),
                      if (locked) ...[
                        const SizedBox(width: 5),
                        const Icon(Icons.lock_outline, size: 13),
                      ],
                    ],
                  ),
                  labelStyle: TextStyle(
                    color: active
                        ? AuraColors.pearlescent
                        : AuraColors.textSecondary,
                    fontSize: 13,
                  ),
                  onSelected: (_) {
                    HapticFeedback.selectionClick();
                    if (locked) {
                      Navigator.of(context).pop();
                      onRequestPlus('${noise.label} Noise');
                      return;
                    }
                    onSelectNoise(noise);
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                const Text(
                  'Mask Level',
                  style: TextStyle(fontSize: 12.5, color: AuraColors.textSecondary),
                ),
                Expanded(
                  child: Slider(
                    value: noiseBalance,
                    activeColor: mode.palette.accent,
                    onChanged: onNoiseBalanceChanged,
                  ),
                ),
              ],
            ),
            const Divider(height: 24, color: Color(0x1AFFFFFF)),
            const Text(
              'NATURE ELEMENTS',
              style: TextStyle(
                fontSize: 11,
                letterSpacing: 1.8,
                color: AuraColors.textMuted,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: NatureLayerType.values.map((layer) {
                final active = layer == selectedNature;
                final locked = layer.isPremium && !isAuraPlus;
                return ChoiceChip(
                  selected: active,
                  backgroundColor: AuraColors.surfaceGlass,
                  selectedColor: mode.palette.accent.withValues(alpha: 0.25),
                  side: BorderSide(
                    color: active
                        ? mode.palette.accent
                        : AuraColors.surfaceBorder,
                  ),
                  label: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(layer.label),
                      if (locked) ...[
                        const SizedBox(width: 5),
                        const Icon(Icons.lock_outline, size: 13),
                      ],
                    ],
                  ),
                  labelStyle: TextStyle(
                    color: active
                        ? AuraColors.pearlescent
                        : AuraColors.textSecondary,
                    fontSize: 13,
                  ),
                  onSelected: (_) {
                    HapticFeedback.selectionClick();
                    if (locked) {
                      Navigator.of(context).pop();
                      onRequestPlus('${layer.label} Nature Layer');
                      return;
                    }
                    onSelectNature(layer);
                  },
                );
              }).toList(),
            ),
            if (selectedNature != NatureLayerType.none) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  const Text(
                    'Nature Mix',
                    style:
                        TextStyle(fontSize: 12.5, color: AuraColors.textSecondary),
                  ),
                  Expanded(
                    child: Slider(
                      value: natureBalance,
                      activeColor: mode.palette.accent,
                      onChanged: onNatureBalanceChanged,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
