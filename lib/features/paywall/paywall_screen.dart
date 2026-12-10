import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/aura_colors.dart';
import 'entitlement_controller.dart';

class PaywallScreen extends ConsumerStatefulWidget {
  const PaywallScreen({super.key, this.featureContext});

  final String? featureContext;

  @override
  ConsumerState<PaywallScreen> createState() => _PaywallScreenState();
}

class _PaywallScreenState extends ConsumerState<PaywallScreen> {
  AuraPlan _selectedPlan = AuraPlan.annual;
  bool _submitting = false;

  Future<void> _unlock() async {
    HapticFeedback.mediumImpact();
    setState(() => _submitting = true);
    final ok = await ref
        .read(entitlementProvider.notifier)
        .purchasePlan(_selectedPlan);
    if (!mounted) return;
    setState(() => _submitting = false);
    if (ok) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final entitlement = ref.watch(entitlementProvider);

    return Scaffold(
      backgroundColor: AuraColors.obsidian,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Λ U R Λ  P L U S',
                    style: TextStyle(
                      fontSize: 13,
                      letterSpacing: 4.5,
                      color: AuraColors.lavender,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close paywall',
                    onPressed: () {
                      HapticFeedback.lightImpact();
                      Navigator.of(context).pop(false);
                    },
                    icon: const Icon(
                      Icons.close,
                      color: AuraColors.textSecondary,
                    ),
                  ),
                ],
              ),
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 8),
                      Text(
                        widget.featureContext != null
                            ? 'Unlock ${widget.featureContext}'
                            : 'Full Adaptive Soundscapes',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Personalize every state of your day — from deep study & movement cadence to gentle Smart Alarm mornings.',
                        style: TextStyle(
                          color: AuraColors.textSecondary,
                          height: 1.45,
                        ),
                      ),
                      const SizedBox(height: 22),
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: AuraColors.surfaceGlass,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: AuraColors.surfaceBorder),
                        ),
                        child: const Column(
                          children: [
                            _PerkRow(
                                text: 'Study, Recovery & Move cadence modes'),
                            SizedBox(height: 10),
                            _PerkRow(
                                text: '6 Colored Noise profiles & Nature mixer'),
                            SizedBox(height: 10),
                            _PerkRow(
                                text: 'Smart Alarm gentle acoustic wake-up ramp'),
                            SizedBox(height: 10),
                            _PerkRow(
                                text: 'Weather & solar brightness adaptation'),
                          ],
                        ),
                      ),
                      const SizedBox(height: 22),
                      ...AuraPlan.values.map((plan) {
                        final selected = plan == _selectedPlan;
                        return GestureDetector(
                          onTap: () {
                            HapticFeedback.selectionClick();
                            setState(() => _selectedPlan = plan);
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 240),
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 15,
                            ),
                            decoration: BoxDecoration(
                              color: selected
                                  ? AuraColors.lavender.withValues(alpha: 0.16)
                                  : AuraColors.surfaceGlass,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: selected
                                    ? AuraColors.lavender
                                    : AuraColors.surfaceBorder,
                              ),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        plan.title,
                                        style: const TextStyle(
                                          fontSize: 15.5,
                                          fontWeight: FontWeight.w600,
                                          color: AuraColors.pearlescent,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        plan.subtitle,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: AuraColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Text(
                                  plan.priceLabel,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    color: AuraColors.pearlescent,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AuraColors.pearlescent,
                    foregroundColor: AuraColors.obsidian,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(32),
                    ),
                  ),
                  onPressed: _submitting ? null : _unlock,
                  child: Text(
                    _submitting
                        ? 'Activating...'
                        : (_selectedPlan == AuraPlan.annual
                            ? 'Start 7-Day Free Trial'
                            : 'Unlock ${_selectedPlan.title}'),
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.6,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Center(
                child: TextButton(
                  onPressed: entitlement.isRestoring
                      ? null
                      : () async {
                          final ok = await ref
                              .read(entitlementProvider.notifier)
                              .restorePurchases();
                          if (ok && context.mounted) {
                            Navigator.of(context).pop(true);
                          }
                        },
                  child: Text(
                    entitlement.isRestoring
                        ? 'Restoring...'
                        : 'Restore Purchases',
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AuraColors.textSecondary,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PerkRow extends StatelessWidget {
  const _PerkRow({required this.text});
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
            style: const TextStyle(
              fontSize: 13.5,
              color: AuraColors.pearlescent,
            ),
          ),
        ),
      ],
    );
  }
}
