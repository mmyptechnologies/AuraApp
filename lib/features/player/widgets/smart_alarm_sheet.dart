import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/circadian/solar_calculator.dart';
import '../../../core/theme/aura_colors.dart';
import '../../../engine/smart_alarm_controller.dart';
import '../../../engine/sound_mode.dart';

class SmartAlarmSheet extends StatefulWidget {
  const SmartAlarmSheet({
    super.key,
    required this.mode,
    required this.config,
    required this.cadenceEnabled,
    required this.weatherLabel,
    required this.isAuraPlus,
    required this.onSaveAlarm,
    required this.onPreviewWakeRamp,
    required this.onToggleCadence,
    required this.onSyncWeather,
    required this.onRequestPlus,
  });

  final AuraMode mode;
  final SmartAlarmConfig config;
  final bool cadenceEnabled;
  final String weatherLabel;
  final bool isAuraPlus;
  final ValueChanged<SmartAlarmConfig> onSaveAlarm;
  final VoidCallback onPreviewWakeRamp;
  final ValueChanged<bool> onToggleCadence;
  final Future<WeatherMood> Function() onSyncWeather;
  final ValueChanged<String> onRequestPlus;

  @override
  State<SmartAlarmSheet> createState() => _SmartAlarmSheetState();
}

class _SmartAlarmSheetState extends State<SmartAlarmSheet> {
  late SmartAlarmConfig _draft;
  bool _syncingWeather = false;

  @override
  void initState() {
    super.initState();
    _draft = widget.config;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AuraColors.cosmicDeep,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(
          top: BorderSide(color: widget.mode.palette.accent.withValues(alpha: 0.25)),
        ),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 28),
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
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Smart Alarm & Sensors',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Gentle acoustic wake ramp & context adaptation.',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: AuraColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Switch(
                  value: _draft.enabled,
                  activeThumbColor: widget.mode.palette.accent,
                  onChanged: (val) {
                    if (!widget.isAuraPlus && val) {
                      Navigator.of(context).pop();
                      widget.onRequestPlus('Smart Alarm');
                      return;
                    }
                    HapticFeedback.selectionClick();
                    setState(() => _draft = _draft.copyWith(enabled: val));
                    widget.onSaveAlarm(_draft);
                  },
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AuraColors.surfaceGlass,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AuraColors.surfaceBorder),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Wake Target',
                          style: TextStyle(color: AuraColors.textSecondary),
                        ),
                      ),
                      IconButton(
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(
                          minWidth: 32,
                          minHeight: 32,
                        ),
                        onPressed: () {
                          final totalMins =
                              (_draft.wakeHour * 60 + _draft.wakeMinute - 15 + 1440) %
                                  1440;
                          setState(() {
                            _draft = _draft.copyWith(
                              wakeHour: totalMins ~/ 60,
                              wakeMinute: totalMins % 60,
                            );
                          });
                          widget.onSaveAlarm(_draft);
                        },
                        icon: const Icon(
                          Icons.remove,
                          size: 18,
                          color: AuraColors.pearlescent,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        _draft.formattedTime,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: AuraColors.pearlescent,
                        ),
                      ),
                      const SizedBox(width: 4),
                      IconButton(
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(
                          minWidth: 32,
                          minHeight: 32,
                        ),
                        onPressed: () {
                          final totalMins =
                              (_draft.wakeHour * 60 + _draft.wakeMinute + 15) %
                                  1440;
                          setState(() {
                            _draft = _draft.copyWith(
                              wakeHour: totalMins ~/ 60,
                              wakeMinute: totalMins % 60,
                            );
                          });
                          widget.onSaveAlarm(_draft);
                        },
                        icon: const Icon(
                          Icons.add,
                          size: 18,
                          color: AuraColors.pearlescent,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Wake Ramp',
                          style: TextStyle(color: AuraColors.textSecondary),
                        ),
                      ),
                      Wrap(
                        spacing: 6,
                        children: [5, 10, 15].map((mins) {
                          final active = _draft.rampWindowMinutes == mins;
                          return ChoiceChip(
                            label: Text('${mins}m'),
                            selected: active,
                            visualDensity: VisualDensity.compact,
                            backgroundColor: AuraColors.surfaceGlass,
                            selectedColor: widget.mode.palette.accent
                                .withValues(alpha: 0.25),
                            checkmarkColor: AuraColors.pearlescent,
                            side: BorderSide(
                              color: active
                                  ? widget.mode.palette.accent
                                  : AuraColors.surfaceBorder,
                            ),
                            labelStyle: TextStyle(
                              color: active
                                  ? AuraColors.pearlescent
                                  : AuraColors.textSecondary,
                              fontSize: 12.5,
                            ),
                            onSelected: (_) {
                              setState(() {
                                _draft =
                                    _draft.copyWith(rampWindowMinutes: mins);
                              });
                              widget.onSaveAlarm(_draft);
                            },
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: AuraColors.pearlescent,
                  side: BorderSide(
                    color: widget.mode.palette.accent.withValues(alpha: 0.4),
                  ),
                ),
                onPressed: () {
                  if (!widget.isAuraPlus) {
                    Navigator.of(context).pop();
                    widget.onRequestPlus('Smart Alarm');
                    return;
                  }
                  Navigator.of(context).pop();
                  widget.onPreviewWakeRamp();
                },
                child: const Text('Preview Gentle Wake Ramp'),
              ),
            ),
            const Divider(height: 24, color: Color(0x1AFFFFFF)),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'Move Cadence Sync',
                style: TextStyle(color: AuraColors.pearlescent, fontSize: 14.5),
              ),
              subtitle: const Text(
                'Adapt BPM to walking/running step rhythm',
                style: TextStyle(color: AuraColors.textSecondary, fontSize: 12),
              ),
              value: widget.cadenceEnabled,
              activeThumbColor: widget.mode.palette.accent,
              onChanged: widget.onToggleCadence,
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'Weather & Sunlight Adaptation',
                style: TextStyle(color: AuraColors.pearlescent, fontSize: 14.5),
              ),
              subtitle: Text(
                'Current tone: ${widget.weatherLabel}',
                style: const TextStyle(
                    color: AuraColors.textSecondary, fontSize: 12),
              ),
              trailing: TextButton(
                onPressed: _syncingWeather
                    ? null
                    : () async {
                        final messenger = ScaffoldMessenger.of(context);
                        setState(() => _syncingWeather = true);
                        final mood = await widget.onSyncWeather();
                        if (!mounted) return;
                        setState(() => _syncingWeather = false);
                        messenger.showSnackBar(
                          SnackBar(
                            content: Text(
                              'Weather tone updated: ${mood.label}',
                            ),
                          ),
                        );
                      },
                child: Text(
                  _syncingWeather ? 'Syncing...' : 'Sync',
                  style: TextStyle(color: widget.mode.palette.accent),
                ),
              ),
            ),
          ],
        ),
      ),
      ),
      ),
    );
  }
}
