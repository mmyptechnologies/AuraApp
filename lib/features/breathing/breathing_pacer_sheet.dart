import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/aura_colors.dart';

class BreathingProtocol {
  const BreathingProtocol({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.inhaleSec,
    required this.holdInSec,
    required this.exhaleSec,
    required this.holdOutSec,
  });

  final String id;
  final String name;
  final String subtitle;
  final int inhaleSec;
  final int holdInSec;
  final int exhaleSec;
  final int holdOutSec;

  static const List<BreathingProtocol> presets = [
    BreathingProtocol(
      id: 'box',
      name: 'Box 4-4-4-4',
      subtitle: 'Calm focus & stress reset',
      inhaleSec: 4,
      holdInSec: 4,
      exhaleSec: 4,
      holdOutSec: 4,
    ),
    BreathingProtocol(
      id: 'sleep_478',
      name: '4-7-8 Sleep',
      subtitle: 'Downshift nervous system for rest',
      inhaleSec: 4,
      holdInSec: 7,
      exhaleSec: 8,
      holdOutSec: 0,
    ),
    BreathingProtocol(
      id: 'coherent',
      name: 'Coherent 5.5s',
      subtitle: 'Balanced HRV resonance',
      inhaleSec: 6,
      holdInSec: 0,
      exhaleSec: 6,
      holdOutSec: 0,
    ),
    BreathingProtocol(
      id: 'energize',
      name: 'Energize 4-2',
      subtitle: 'Gentle morning alertness',
      inhaleSec: 4,
      holdInSec: 0,
      exhaleSec: 2,
      holdOutSec: 0,
    ),
  ];
}

enum _BreathPhase { inhale, holdIn, exhale, holdOut }

class BreathingPacerSheet extends StatefulWidget {
  const BreathingPacerSheet({super.key, required this.accent});

  final Color accent;

  @override
  State<BreathingPacerSheet> createState() => _BreathingPacerSheetState();
}

class _BreathingPacerSheetState extends State<BreathingPacerSheet> {
  BreathingProtocol _protocol = BreathingProtocol.presets.first;
  Timer? _timer;
  bool _running = false;
  _BreathPhase _phase = _BreathPhase.inhale;
  int _remaining = 4;
  int _cycles = 0;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  int _durationFor(_BreathPhase p) => switch (p) {
        _BreathPhase.inhale => _protocol.inhaleSec,
        _BreathPhase.holdIn => _protocol.holdInSec,
        _BreathPhase.exhale => _protocol.exhaleSec,
        _BreathPhase.holdOut => _protocol.holdOutSec,
      };

  String get _phaseLabel => switch (_phase) {
        _BreathPhase.inhale => 'Inhale',
        _BreathPhase.holdIn => 'Hold',
        _BreathPhase.exhale => 'Exhale',
        _BreathPhase.holdOut => 'Rest',
      };

  double get _ringScale => switch (_phase) {
        _BreathPhase.inhale => _running ? 1.0 : 0.72,
        _BreathPhase.holdIn => 1.0,
        _BreathPhase.exhale => 0.62,
        _BreathPhase.holdOut => 0.62,
      };

  void _advancePhase() {
    var nextIndex = (_phase.index + 1) % _BreathPhase.values.length;
    while (_durationFor(_BreathPhase.values[nextIndex]) == 0) {
      if (nextIndex == 0) _cycles++;
      nextIndex = (nextIndex + 1) % _BreathPhase.values.length;
    }
    if (nextIndex == 0) _cycles++;
    _phase = _BreathPhase.values[nextIndex];
    _remaining = _durationFor(_phase);
    HapticFeedback.selectionClick();
  }

  void _toggle() {
    if (_running) {
      _timer?.cancel();
      setState(() => _running = false);
      return;
    }
    HapticFeedback.mediumImpact();
    setState(() {
      _running = true;
      _phase = _BreathPhase.inhale;
      _remaining = _protocol.inhaleSec;
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        if (_remaining > 1) {
          _remaining--;
        } else {
          _advancePhase();
        }
      });
    });
  }

  void _selectProtocol(BreathingProtocol p) {
    _timer?.cancel();
    setState(() {
      _protocol = p;
      _running = false;
      _phase = _BreathPhase.inhale;
      _remaining = p.inhaleSec;
      _cycles = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AuraColors.cosmicDeep,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(
          top: BorderSide(color: widget.accent.withValues(alpha: 0.25)),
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
                Text(
                  'Guided Breathing Pacer',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 4),
                Text(
                  _protocol.subtitle,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: BreathingProtocol.presets.map((p) {
                    final active = p.id == _protocol.id;
                    return ChoiceChip(
                      label: Text(p.name),
                      selected: active,
                      backgroundColor: AuraColors.surfaceGlass,
                      selectedColor: widget.accent.withValues(alpha: 0.25),
                      checkmarkColor: AuraColors.pearlescent,
                      side: BorderSide(
                        color: active ? widget.accent : AuraColors.surfaceBorder,
                      ),
                      labelStyle: TextStyle(
                        color: active
                            ? AuraColors.pearlescent
                            : AuraColors.textSecondary,
                        fontSize: 12.5,
                      ),
                      onSelected: (_) => _selectProtocol(p),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 24),
                Center(
                  child: AnimatedScale(
                    scale: _ringScale,
                    duration: Duration(
                      milliseconds:
                          _running ? (_durationFor(_phase) * 900).clamp(600, 7000) : 300,
                    ),
                    curve: Curves.easeInOut,
                    child: Container(
                      width: 156,
                      height: 156,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            widget.accent.withValues(alpha: 0.34),
                            widget.accent.withValues(alpha: 0.04),
                          ],
                        ),
                        border: Border.all(
                          color: widget.accent.withValues(alpha: 0.7),
                          width: 2,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            _running ? _phaseLabel.toUpperCase() : 'READY',
                            style: const TextStyle(
                              fontSize: 13,
                              letterSpacing: 3,
                              color: AuraColors.pearlescent,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${_running ? _remaining : _protocol.inhaleSec}s',
                            style: TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.w300,
                              color: widget.accent,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Center(
                  child: Text(
                    'Cycles completed: $_cycles',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AuraColors.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AuraColors.pearlescent,
                      foregroundColor: AuraColors.obsidian,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                    ),
                    onPressed: _toggle,
                    child: Text(
                      _running ? 'Pause Pacer' : 'Start Breathing',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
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
