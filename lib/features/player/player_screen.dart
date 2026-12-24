import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/aura_colors.dart';
import '../../engine/aura_session_controller.dart';
import '../../engine/sound_mode.dart';
import '../auth/auth_repository.dart';
import '../auth/profile_sheet.dart';
import '../breathing/breathing_pacer_sheet.dart';
import '../insights/state_insights_sheet.dart';
import '../journal/mood_checkin_sheet.dart';
import '../journal/mood_journal_service.dart';
import '../paywall/entitlement_controller.dart';
import '../paywall/paywall_screen.dart';
import '../scenes/scenes_sheet.dart';
import 'widgets/aura_orb_canvas.dart';
import 'widgets/mode_selector.dart';
import 'widgets/session_timer_sheet.dart';
import 'widgets/smart_alarm_sheet.dart';
import 'widgets/sound_layers_sheet.dart';

class PlayerScreen extends ConsumerStatefulWidget {
  const PlayerScreen({super.key});

  @override
  ConsumerState<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends ConsumerState<PlayerScreen> {
  Timer? _idleTimer;
  bool _controlsDimmed = false;

  @override
  void initState() {
    super.initState();
    _armIdleFade();
  }

  @override
  void dispose() {
    _idleTimer?.cancel();
    super.dispose();
  }

  void _armIdleFade() {
    _idleTimer?.cancel();
    if (_controlsDimmed) {
      setState(() => _controlsDimmed = false);
    }
    _idleTimer = Timer(const Duration(seconds: 7), () {
      if (!mounted) return;
      final playing = ref.read(auraSessionProvider).isPlaying;
      if (playing) {
        setState(() => _controlsDimmed = true);
      }
    });
  }

  void _openPaywall(String? featureContext) {
    Navigator.of(context).push(
      MaterialPageRoute<bool>(
        fullscreenDialog: true,
        builder: (_) => PaywallScreen(featureContext: featureContext),
      ),
    );
  }

  String _formatDuration(Duration d) {
    final mins = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final secs = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    final hrs = d.inHours;
    return hrs > 0 ? '$hrs:$mins:$secs' : '$mins:$secs';
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(auraSessionProvider);
    final entitlement = ref.watch(entitlementProvider);
    final auth = ref.watch(authProvider);
    final controller = ref.read(auraSessionProvider.notifier);
    final palette = session.mode.palette;
    final totalWeeklyMinutes =
        session.weeklyMinutes.values.fold(0, (sum, v) => sum + v);

    return Listener(
      onPointerDown: (_) => _armIdleFade(),
      child: Scaffold(
        backgroundColor: AuraColors.obsidian,
        body: Stack(
          children: [
            Positioned.fill(
              child: AuraOrbCanvas(
                palette: palette,
                isPlaying: session.isPlaying,
                sampleRms: controller.sampleAudioRms,
                onTapOrb: () {
                  HapticFeedback.mediumImpact();
                  _armIdleFade();
                  controller.togglePlayback();
                },
              ),
            ),
            SafeArea(
              child: AnimatedOpacity(
                opacity: (_controlsDimmed && session.isPlaying) ? 0.22 : 1.0,
                duration: const Duration(milliseconds: 650),
                curve: Curves.easeOut,
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                  child: Column(
                    children: [
                      // Top Header: Wordmark, Plus, Insights, Timer
                      Row(
                        children: [
                          const Text(
                            'Λ U R Λ',
                            style: TextStyle(
                              fontSize: 15,
                              letterSpacing: 6,
                              fontWeight: FontWeight.w400,
                              color: AuraColors.pearlescent,
                            ),
                          ),
                          const Spacer(),
                          if (!entitlement.isAuraPlus) ...[
                            GestureDetector(
                              onTap: () => _openPaywall(null),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: palette.accent.withValues(alpha: 0.18),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color:
                                        palette.accent.withValues(alpha: 0.45),
                                  ),
                                ),
                                child: const Text(
                                  'PLUS',
                                  style: TextStyle(
                                    fontSize: 10,
                                    letterSpacing: 1.4,
                                    fontWeight: FontWeight.w600,
                                    color: AuraColors.pearlescent,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 4),
                          ],
                          IconButton(
                            tooltip: 'Flow Insights',
                            onPressed: () {
                              HapticFeedback.lightImpact();
                              showModalBottomSheet<void>(
                                context: context,
                                backgroundColor: Colors.transparent,
                                isScrollControlled: true,
                                builder: (_) => Consumer(
                                  builder: (ctx, modalRef, _) {
                                    final s = modalRef.watch(auraSessionProvider);
                                    return StateInsightsSheet(
                                      mode: s.mode,
                                      wakeHour: s.wakeHour,
                                      sleepHour: s.sleepHour,
                                      circadian: s.circadian,
                                      weeklyMinutes: s.weeklyMinutes,
                                      heartRateBpm: s.heartRateBpm,
                                      spatialOrbitEnabled:
                                          s.spatialOrbitEnabled,
                                      onToggleSpatialOrbit:
                                          controller.setSpatialOrbit,
                                      onSyncHealth: controller.syncBiometrics,
                                    );
                                  },
                                ),
                              );
                            },
                            icon: const Icon(
                              Icons.insights_outlined,
                              color: AuraColors.textSecondary,
                            ),
                          ),
                          IconButton(
                            tooltip: 'Session Timer',
                            onPressed: () {
                              HapticFeedback.lightImpact();
                              showModalBottomSheet<void>(
                                context: context,
                                backgroundColor: Colors.transparent,
                                builder: (_) => SessionTimerSheet(
                                  mode: session.mode,
                                  activeRemaining: session.timerRemaining,
                                  onStartTimer: controller.startTimer,
                                  onCancelTimer: controller.cancelTimer,
                                ),
                              );
                            },
                            icon: Icon(
                              session.hasActiveTimer
                                  ? Icons.timer
                                  : Icons.timer_outlined,
                              color: session.hasActiveTimer
                                  ? palette.accent
                                  : AuraColors.textSecondary,
                            ),
                          ),
                          IconButton(
                            tooltip: 'Account Profile',
                            onPressed: () {
                              HapticFeedback.lightImpact();
                              final streak = ref
                                  .read(moodJournalProvider.notifier)
                                  .computeStreakDays();
                              showModalBottomSheet<void>(
                                context: context,
                                backgroundColor: Colors.transparent,
                                isScrollControlled: true,
                                builder: (_) => ProfileSheet(
                                  streakDays: streak,
                                  totalWeeklyMinutes: totalWeeklyMinutes,
                                  accent: palette.accent,
                                ),
                              );
                            },
                            icon: auth.user != null && !auth.user!.isGuest
                                ? CircleAvatar(
                                    radius: 12,
                                    backgroundColor:
                                        palette.accent.withValues(alpha: 0.25),
                                    child: Text(
                                      auth.user!.initials,
                                      style: TextStyle(
                                        fontSize: 10,
                                        color: palette.accent,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  )
                                : const Icon(
                                    Icons.person_outline,
                                    color: AuraColors.textSecondary,
                                  ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 6),
                      _CircadianPill(
                        label: session.circadian.phase.label,
                        energy: session.circadian.energyIndex,
                        accent: palette.accent,
                      ),

                      if (session.timerRemaining != null) ...[
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: AuraColors.surfaceGlass,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: palette.accent.withValues(alpha: 0.3),
                            ),
                          ),
                          child: Text(
                            _formatDuration(session.timerRemaining!),
                            style: const TextStyle(
                              fontSize: 12.5,
                              letterSpacing: 1.5,
                              color: AuraColors.pearlescent,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ),
                      ],

                      const Spacer(),

                      IgnorePointer(
                        child: Column(
                          children: [
                            Text(
                              session.mode.title.toUpperCase(),
                              style: const TextStyle(
                                fontSize: 13,
                                letterSpacing: 4.5,
                                fontWeight: FontWeight.w500,
                                color: AuraColors.pearlescent,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              session.isBusy
                                  ? 'Synthesizing soundscape...'
                                  : (session.isPlaying
                                      ? _activeSubtitle(session)
                                      : 'Tap orb to begin'),
                              style: const TextStyle(
                                fontSize: 12.5,
                                letterSpacing: 0.5,
                                color: AuraColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 16),

                      // Sound Layers & Smart Alarm quick pills
                      Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 10,
                        runSpacing: 8,
                        children: [
                          _QuickToolPill(
                            icon: Icons.tune,
                            label: session.natureLayer == NatureLayerType.none
                                ? '${session.noiseType.label} Noise'
                                : '${session.noiseType.label} + ${session.natureLayer.label}',
                            accent: palette.accent,
                            onTap: () {
                              HapticFeedback.lightImpact();
                              showModalBottomSheet<void>(
                                context: context,
                                backgroundColor: Colors.transparent,
                                isScrollControlled: true,
                                builder: (_) => Consumer(
                                  builder: (ctx, modalRef, _) {
                                    final s = modalRef.watch(auraSessionProvider);
                                    final plus = modalRef
                                        .watch(entitlementProvider)
                                        .isAuraPlus;
                                    return SoundLayersSheet(
                                      mode: s.mode,
                                      selectedNoise: s.noiseType,
                                      noiseBalance: s.noiseBalance,
                                      selectedNature: s.natureLayer,
                                      natureBalance: s.natureBalance,
                                      isAuraPlus: plus,
                                      onSelectNoise: controller.setNoiseLayer,
                                      onNoiseBalanceChanged:
                                          controller.setNoiseBalance,
                                      onSelectNature: controller.setNatureLayer,
                                      onNatureBalanceChanged:
                                          controller.setNatureBalance,
                                      onRequestPlus: _openPaywall,
                                    );
                                  },
                                ),
                              );
                            },
                          ),
                          _QuickToolPill(
                            icon: session.smartAlarm.enabled
                                ? Icons.alarm_on
                                : Icons.alarm,
                            label: session.smartAlarm.enabled
                                ? session.smartAlarm.formattedTime
                                : 'Smart Alarm',
                            accent: palette.accent,
                            onTap: () {
                              HapticFeedback.lightImpact();
                              showModalBottomSheet<void>(
                                context: context,
                                backgroundColor: Colors.transparent,
                                isScrollControlled: true,
                                builder: (_) => Consumer(
                                  builder: (ctx, modalRef, _) {
                                    final s = modalRef.watch(auraSessionProvider);
                                    final plus = modalRef
                                        .watch(entitlementProvider)
                                        .isAuraPlus;
                                    return SmartAlarmSheet(
                                      mode: s.mode,
                                      config: s.smartAlarm,
                                      cadenceEnabled:
                                          s.contextInfo.cadenceTrackingEnabled,
                                      weatherLabel:
                                          s.contextInfo.weatherMood.label,
                                      isAuraPlus: plus,
                                      onSaveAlarm: controller.updateSmartAlarm,
                                      onPreviewWakeRamp:
                                          controller.previewWakeRamp,
                                      onToggleCadence:
                                          controller.setCadenceTracking,
                                      onSyncWeather: controller.refreshWeather,
                                      onRequestPlus: _openPaywall,
                                    );
                                  },
                                ),
                              );
                            },
                          ),
                          _QuickToolPill(
                            icon: Icons.air,
                            label: 'Breathe',
                            accent: palette.accent,
                            onTap: () {
                              HapticFeedback.lightImpact();
                              showModalBottomSheet<void>(
                                context: context,
                                backgroundColor: Colors.transparent,
                                isScrollControlled: true,
                                builder: (_) => BreathingPacerSheet(
                                  accent: palette.accent,
                                ),
                              );
                            },
                          ),
                          _QuickToolPill(
                            icon: Icons.bookmarks_outlined,
                            label: 'Scenes',
                            accent: palette.accent,
                            onTap: () {
                              HapticFeedback.lightImpact();
                              showModalBottomSheet<void>(
                                context: context,
                                backgroundColor: Colors.transparent,
                                isScrollControlled: true,
                                builder: (_) => ScenesSheet(
                                  session: session,
                                  accent: palette.accent,
                                  onApplyScene: controller.applyScene,
                                ),
                              );
                            },
                          ),
                          _QuickToolPill(
                            icon: Icons.mood_outlined,
                            label: 'Check-In',
                            accent: palette.accent,
                            onTap: () {
                              HapticFeedback.lightImpact();
                              showModalBottomSheet<void>(
                                context: context,
                                backgroundColor: Colors.transparent,
                                isScrollControlled: true,
                                builder: (_) => MoodCheckInSheet(
                                  accent: palette.accent,
                                ),
                              );
                            },
                          ),
                        ],
                      ),

                      const SizedBox(height: 10),

                      Row(
                        children: [
                          const Icon(
                            Icons.grain,
                            size: 16,
                            color: AuraColors.textMuted,
                          ),
                          Expanded(
                            child: SliderTheme(
                              data: SliderTheme.of(context).copyWith(
                                trackHeight: 2,
                                thumbShape: const RoundSliderThumbShape(
                                  enabledThumbRadius: 6,
                                ),
                                overlayShape: const RoundSliderOverlayShape(
                                  overlayRadius: 14,
                                ),
                                activeTrackColor: palette.accent,
                                inactiveTrackColor:
                                    AuraColors.textMuted.withValues(alpha: 0.25),
                                thumbColor: AuraColors.pearlescent,
                              ),
                              child: Slider(
                                value: session.intensity,
                                min: 0.15,
                                max: 1.0,
                                onChanged: (val) => controller.setIntensity(val),
                              ),
                            ),
                          ),
                          const Icon(
                            Icons.waves,
                            size: 16,
                            color: AuraColors.textMuted,
                          ),
                        ],
                      ),

                      const SizedBox(height: 8),

                      ModeSelector(
                        selectedMode: session.mode,
                        isAuraPlus: entitlement.isAuraPlus,
                        onSelect: (mode) {
                          if (mode.isPremium && !entitlement.isAuraPlus) {
                            _openPaywall('${mode.title} Mode');
                            return;
                          }
                          controller.selectMode(mode);
                        },
                      ),
                      const SizedBox(height: 6),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _activeSubtitle(AuraSessionState session) {
    if (session.mode == AuraMode.move &&
        session.contextInfo.detectedCadenceBpm != null) {
      return '${session.contextInfo.detectedCadenceBpm!.round()} BPM cadence sync';
    }
    return session.mode.subtitle;
  }
}

class _QuickToolPill extends StatelessWidget {
  const _QuickToolPill({
    required this.icon,
    required this.label,
    required this.accent,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
        decoration: BoxDecoration(
          color: AuraColors.surfaceGlass,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: accent.withValues(alpha: 0.28)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: accent),
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                color: AuraColors.textPrimary,
                letterSpacing: 0.3,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CircadianPill extends StatelessWidget {
  const _CircadianPill({
    required this.label,
    required this.energy,
    required this.accent,
  });

  final String label;
  final double energy;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final int pct = (energy * 100).round();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
      decoration: BoxDecoration(
        color: AuraColors.surfaceGlass,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AuraColors.surfaceBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: accent, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            '$label • $pct%',
            style: const TextStyle(
              fontSize: 11,
              letterSpacing: 0.3,
              color: AuraColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
