import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/aura_colors.dart';
import '../../../engine/sound_mode.dart';

class SessionTimerSheet extends StatelessWidget {
  const SessionTimerSheet({
    super.key,
    required this.mode,
    required this.activeRemaining,
    required this.onStartTimer,
    required this.onCancelTimer,
  });

  final AuraMode mode;
  final Duration? activeRemaining;
  final ValueChanged<Duration> onStartTimer;
  final VoidCallback onCancelTimer;

  static const List<int> _presetsMinutes = [15, 25, 45, 60, 90];

  @override
  Widget build(BuildContext context) {
    final String heading =
        mode == AuraMode.sleep ? 'Sleep Fade-Out Timer' : 'Focus Session Timer';
    final String subheading = mode == AuraMode.sleep
        ? 'Soundscape gently fades out over 6 seconds when complete.'
        : 'Stay immersed until the timer completes with a gentle fade.';

    return Container(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
      decoration: BoxDecoration(
        color: AuraColors.cosmicDeep,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(
          top: BorderSide(color: mode.palette.accent.withValues(alpha: 0.25)),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 38,
              height: 4,
              margin: const EdgeInsets.only(bottom: 20),
              decoration: BoxDecoration(
                color: AuraColors.textMuted,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          Text(heading, style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 6),
          Text(subheading, style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 22),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: _presetsMinutes.map((mins) {
              return ActionChip(
                label: Text('$mins min'),
                backgroundColor: AuraColors.surfaceGlass,
                side: BorderSide(
                  color: mode.palette.accent.withValues(alpha: 0.35),
                ),
                labelStyle: const TextStyle(
                  color: AuraColors.pearlescent,
                  letterSpacing: 0.6,
                ),
                onPressed: () {
                  HapticFeedback.mediumImpact();
                  onStartTimer(Duration(minutes: mins));
                  Navigator.of(context).pop();
                },
              );
            }).toList(),
          ),
          if (activeRemaining != null) ...[
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: AuraColors.pearlescent,
                  side: BorderSide(
                    color: mode.palette.accent.withValues(alpha: 0.45),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                onPressed: () {
                  HapticFeedback.lightImpact();
                  onCancelTimer();
                  Navigator.of(context).pop();
                },
                child: const Text('Cancel Active Timer'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
