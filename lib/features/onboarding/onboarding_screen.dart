import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/aura_colors.dart';
import '../../engine/aura_session_controller.dart';
import '../../engine/sound_mode.dart';
import '../paywall/entitlement_controller.dart';
import '../paywall/paywall_screen.dart';
import '../player/widgets/aura_orb_canvas.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _pageIndex = 0;
  AuraMode _preferredMode = AuraMode.focus;
  int _wakeHour = 7;
  int _sleepHour = 23;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _nextPage() {
    HapticFeedback.lightImpact();
    if (_pageIndex < 2) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 520),
        curve: Curves.easeOutCubic,
      );
    } else {
      _finish();
    }
  }

  Future<void> _finish() async {
    HapticFeedback.mediumImpact();
    await ref.read(auraSessionProvider.notifier).completeOnboarding(
          preferredMode: _preferredMode,
          wakeHour: _wakeHour,
          sleepHour: _sleepHour,
        );
  }

  @override
  Widget build(BuildContext context) {
    final palette = _preferredMode.palette;

    return Scaffold(
      backgroundColor: AuraColors.obsidian,
      body: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: Opacity(
                opacity: _pageIndex == 0 ? 0.92 : 0.42,
                child: AuraOrbCanvas(
                  palette: palette,
                  isPlaying: false,
                  sampleRms: () => 0.14,
                  onTapOrb: () {},
                ),
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
                      Row(
                        children: List.generate(3, (i) {
                          final active = i == _pageIndex;
                          return AnimatedContainer(
                            duration: const Duration(milliseconds: 300),
                            margin: const EdgeInsets.only(left: 6),
                            width: active ? 20 : 6,
                            height: 6,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(3),
                              color: active
                                  ? palette.accent
                                  : AuraColors.textMuted,
                            ),
                          );
                        }),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: PageView(
                    controller: _pageController,
                    onPageChanged: (i) => setState(() => _pageIndex = i),
                    children: [
                      _WelcomeStep(onContinue: _nextPage),
                      _CalibrateStep(
                        selectedMode: _preferredMode,
                        wakeHour: _wakeHour,
                        sleepHour: _sleepHour,
                        onModeChanged: (m) => setState(() => _preferredMode = m),
                        onWakeChanged: (h) => setState(() => _wakeHour = h),
                        onSleepChanged: (h) => setState(() => _sleepHour = h),
                        onContinue: _nextPage,
                      ),
                      _ReadyStep(
                        preferredMode: _preferredMode,
                        onStartFree: _finish,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _WelcomeStep extends StatelessWidget {
  const _WelcomeStep({required this.onContinue});
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
      child: Column(
        children: [
          const Spacer(flex: 3),
          Text('Λ U R Λ', style: Theme.of(context).textTheme.displayLarge),
          const SizedBox(height: 12),
          const Text(
            'Sound for your state.',
            style: TextStyle(
              fontSize: 16,
              letterSpacing: 1.8,
              color: AuraColors.textSecondary,
              fontWeight: FontWeight.w300,
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Real-time generative soundscapes tuned to your circadian rhythm — zero repetition, works offline.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13.5,
              height: 1.55,
              color: AuraColors.textMuted,
            ),
          ),
          const Spacer(),
          _PrimaryAuraButton(label: 'Begin', onPressed: onContinue),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

class _CalibrateStep extends StatelessWidget {
  const _CalibrateStep({
    required this.selectedMode,
    required this.wakeHour,
    required this.sleepHour,
    required this.onModeChanged,
    required this.onWakeChanged,
    required this.onSleepChanged,
    required this.onContinue,
  });

  final AuraMode selectedMode;
  final int wakeHour;
  final int sleepHour;
  final ValueChanged<AuraMode> onModeChanged;
  final ValueChanged<int> onWakeChanged;
  final ValueChanged<int> onSleepChanged;
  final VoidCallback onContinue;

  String _formatHour(int h) {
    final period = h >= 12 ? 'PM' : 'AM';
    final display = h % 12 == 0 ? 12 : h % 12;
    return '$display:00 $period';
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'What brings you here?',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Choose your starting state & daily rhythm so Aura can shape your acoustic curve.',
                    style:
                        TextStyle(color: AuraColors.textSecondary, height: 1.4),
                  ),
                  const SizedBox(height: 22),
                  ...AuraMode.values
                      .where((m) => !m.isPremium)
                      .map((mode) {
                    final active = mode == selectedMode;
                    return GestureDetector(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        onModeChanged(mode);
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 280),
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 18, vertical: 14),
                        decoration: BoxDecoration(
                          color: active
                              ? mode.palette.accent.withValues(alpha: 0.16)
                              : AuraColors.surfaceGlass,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: active
                                ? mode.palette.accent.withValues(alpha: 0.65)
                                : AuraColors.surfaceBorder,
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    mode.title,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w500,
                                      color: AuraColors.pearlescent,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    mode.tagline,
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      color: AuraColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              active
                                  ? Icons.check_circle
                                  : Icons.circle_outlined,
                              color: active
                                  ? mode.palette.accent
                                  : AuraColors.textMuted,
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AuraColors.surfaceGlass,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AuraColors.surfaceBorder),
                    ),
                    child: Column(
                      children: [
                        _HourRow(
                          label: 'Typical Wake',
                          valueText: _formatHour(wakeHour),
                          onMinus: () =>
                              onWakeChanged((wakeHour - 1 + 24) % 24),
                          onPlus: () => onWakeChanged((wakeHour + 1) % 24),
                        ),
                        const Divider(height: 20, color: Color(0x1FFFFFFF)),
                        _HourRow(
                          label: 'Typical Sleep',
                          valueText: _formatHour(sleepHour),
                          onMinus: () =>
                              onSleepChanged((sleepHour - 1 + 24) % 24),
                          onPlus: () => onSleepChanged((sleepHour + 1) % 24),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          _PrimaryAuraButton(label: 'Tune My Aura', onPressed: onContinue),
          const SizedBox(height: 12),
        ],
      ),
    );
  }
}

class _HourRow extends StatelessWidget {
  const _HourRow({
    required this.label,
    required this.valueText,
    required this.onMinus,
    required this.onPlus,
  });

  final String label;
  final String valueText;
  final VoidCallback onMinus;
  final VoidCallback onPlus;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(label, style: const TextStyle(color: AuraColors.textSecondary)),
        const Spacer(),
        IconButton(
          onPressed: onMinus,
          icon: const Icon(Icons.remove, size: 18, color: AuraColors.pearlescent),
        ),
        SizedBox(
          width: 78,
          child: Text(
            valueText,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AuraColors.pearlescent,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        IconButton(
          onPressed: onPlus,
          icon: const Icon(Icons.add, size: 18, color: AuraColors.pearlescent),
        ),
      ],
    );
  }
}

class _ReadyStep extends ConsumerWidget {
  const _ReadyStep({
    required this.preferredMode,
    required this.onStartFree,
  });

  final AuraMode preferredMode;
  final VoidCallback onStartFree;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final billingEnabled = ref.watch(billingConfiguredProvider);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 24),
      child: Column(
        children: [
          const Spacer(),
          Text(
            'Your ${preferredMode.title} Aura is Ready',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 14),
          Text(
            billingEnabled
                ? 'Core Focus, Sleep, and Relax soundscapes are unlocked free and run locally on your device.'
                : 'All adaptive soundscapes, colored noise, nature layers, and smart alarms run locally on your device.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AuraColors.textSecondary,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 28),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AuraColors.surfaceGlass,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: preferredMode.palette.accent.withValues(alpha: 0.35),
              ),
            ),
            child: const Column(
              children: [
                _BulletRow(text: '4-layer local synthesis & pentatonic chimes'),
                SizedBox(height: 10),
                _BulletRow(text: '24h circadian & 110m ultradian adaptation'),
                SizedBox(height: 10),
                _BulletRow(text: 'Background playback & gentle fade timers'),
              ],
            ),
          ),
          const Spacer(flex: 2),
          _PrimaryAuraButton(
            label: 'Enter Soundscape',
            onPressed: onStartFree,
          ),
          if (billingEnabled) ...[
            const SizedBox(height: 6),
            TextButton(
              onPressed: () async {
                await Navigator.of(context).push(
                  MaterialPageRoute<bool>(
                    fullscreenDialog: true,
                    builder: (_) => const PaywallScreen(),
                  ),
                );
                onStartFree();
              },
              child: const Text(
                'Explore Aura Plus',
                style: TextStyle(
                  fontSize: 12.5,
                  color: AuraColors.textSecondary,
                  letterSpacing: 0.4,
                ),
              ),
            ),
          ],
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

class _BulletRow extends StatelessWidget {
  const _BulletRow({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Icon(Icons.auto_awesome, size: 16, color: AuraColors.lavender),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(color: AuraColors.pearlescent, fontSize: 13.5),
          ),
        ),
      ],
    );
  }
}

class _PrimaryAuraButton extends StatelessWidget {
  const _PrimaryAuraButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: AuraColors.pearlescent,
          foregroundColor: AuraColors.obsidian,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(32),
          ),
          elevation: 0,
        ),
        onPressed: onPressed,
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.8,
          ),
        ),
      ),
    );
  }
}
