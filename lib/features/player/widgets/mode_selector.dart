import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/aura_colors.dart';
import '../../../engine/sound_mode.dart';

class ModeSelector extends StatelessWidget {
  const ModeSelector({
    super.key,
    required this.selectedMode,
    required this.isAuraPlus,
    required this.onSelect,
  });

  final AuraMode selectedMode;
  final bool isAuraPlus;
  final ValueChanged<AuraMode> onSelect;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: AuraColors.surfaceGlass,
        borderRadius: BorderRadius.circular(36),
        border: Border.all(
          color: selectedMode.palette.accent.withValues(alpha: 0.24),
        ),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: AuraMode.values.map((mode) {
            final bool active = mode == selectedMode;
            final bool locked = mode.isPremium && !isAuraPlus;
            return GestureDetector(
              onTap: () {
                HapticFeedback.selectionClick();
                onSelect(mode);
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 340),
                curve: Curves.easeOutCubic,
                padding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(28),
                  color: active
                      ? mode.palette.accent.withValues(alpha: 0.20)
                      : Colors.transparent,
                  border: Border.all(
                    color: active
                        ? mode.palette.accent.withValues(alpha: 0.55)
                        : Colors.transparent,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      mode.title,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                        letterSpacing: 0.7,
                        color: active
                            ? AuraColors.pearlescent
                            : AuraColors.textSecondary,
                      ),
                    ),
                    if (locked) ...[
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.lock_outline,
                        size: 12,
                        color: AuraColors.textMuted,
                      ),
                    ],
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}
