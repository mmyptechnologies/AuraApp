import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/circadian/circadian_model.dart';
import '../../core/theme/aura_colors.dart';
import '../../engine/sound_mode.dart';

class StateInsightsSheet extends StatefulWidget {
  const StateInsightsSheet({
    super.key,
    required this.mode,
    required this.wakeHour,
    required this.sleepHour,
    required this.circadian,
    required this.weeklyMinutes,
    this.heartRateBpm,
    required this.spatialOrbitEnabled,
    required this.onToggleSpatialOrbit,
    required this.onSyncHealth,
  });

  final AuraMode mode;
  final int wakeHour;
  final int sleepHour;
  final CircadianSnapshot circadian;
  final Map<AuraMode, int> weeklyMinutes;
  final int? heartRateBpm;
  final bool spatialOrbitEnabled;
  final ValueChanged<bool> onToggleSpatialOrbit;
  final Future<int?> Function() onSyncHealth;

  @override
  State<StateInsightsSheet> createState() => _StateInsightsSheetState();
}

class _StateInsightsSheetState extends State<StateInsightsSheet> {
  bool _syncingHealth = false;

  Future<void> _handleSyncHealth() async {
    if (_syncingHealth) return;
    setState(() => _syncingHealth = true);
    final bpm = await widget.onSyncHealth();
    if (!mounted) return;
    setState(() => _syncingHealth = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          bpm != null
              ? 'Heart rate synced: $bpm BPM'
              : 'No recent heart rate data found. Ensure Health Connect is available and permission is granted.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final mode = widget.mode;
    final wakeHour = widget.wakeHour;
    final sleepHour = widget.sleepHour;
    final circadian = widget.circadian;
    final weeklyMinutes = widget.weeklyMinutes;
    final heartRateBpm = widget.heartRateBpm;
    final spatialOrbitEnabled = widget.spatialOrbitEnabled;
    final onToggleSpatialOrbit = widget.onToggleSpatialOrbit;
    final int totalMinutes =
        weeklyMinutes.values.fold(0, (sum, v) => sum + v);

    return Container(
      decoration: BoxDecoration(
        color: AuraColors.cosmicDeep,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(
          top: BorderSide(color: mode.palette.accent.withValues(alpha: 0.25)),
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
                  'Circadian & Flow Insights',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 6),
                Text(
                  '${circadian.phase.label} • ${(circadian.energyIndex * 100).round()}% biological readiness',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 18),
                Container(
                  height: 132,
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(12, 16, 12, 12),
                  decoration: BoxDecoration(
                    color: AuraColors.surfaceGlass,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AuraColors.surfaceBorder),
                  ),
                  child: CustomPaint(
                    painter: _CircadianCurvePainter(
                      wakeHour: wakeHour,
                      sleepHour: sleepHour,
                      accent: mode.palette.accent,
                      now: DateTime.now(),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: _MetricCard(
                        label: 'THIS WEEK',
                        value: '${totalMinutes}m',
                        sublabel: 'Time in adaptive sound',
                        accent: mode.palette.accent,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: GestureDetector(
                        onTap: _handleSyncHealth,
                        child: _MetricCard(
                          label: 'HEART RATE',
                          value: _syncingHealth
                              ? '...'
                              : (heartRateBpm != null
                                  ? '$heartRateBpm BPM'
                                  : 'Sync'),
                          sublabel: _syncingHealth
                              ? 'Connecting to Health...'
                              : (heartRateBpm != null
                                  ? 'Health pacing active'
                                  : 'Tap to connect Health'),
                          accent: mode.palette.accent,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                const Text(
                  'WEEKLY MODE BALANCE',
                  style: TextStyle(
                    fontSize: 11,
                    letterSpacing: 1.8,
                    color: AuraColors.textMuted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 10),
                ...AuraMode.values.map((m) {
                  final mins = weeklyMinutes[m] ?? 0;
                  final double ratio = totalMinutes == 0
                      ? 0.0
                      : (mins / totalMinutes).clamp(0.0, 1.0);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 74,
                          child: Text(
                            m.title,
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: AuraColors.textSecondary,
                            ),
                          ),
                        ),
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: ratio,
                              minHeight: 6,
                              backgroundColor:
                                  AuraColors.textMuted.withValues(alpha: 0.16),
                              valueColor: AlwaysStoppedAnimation<Color>(
                                m.palette.accent,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        SizedBox(
                          width: 38,
                          child: Text(
                            '${mins}m',
                            textAlign: TextAlign.end,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AuraColors.pearlescent,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
                const Divider(height: 22, color: Color(0x1AFFFFFF)),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Spatial Orbit Audio',
                    style: TextStyle(
                      color: AuraColors.pearlescent,
                      fontSize: 14.5,
                    ),
                  ),
                  subtitle: const Text(
                    'Gentle 360° stereo orbit for chimes & harmonic beds',
                    style: TextStyle(
                      color: AuraColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                  value: spatialOrbitEnabled,
                  activeThumbColor: mode.palette.accent,
                  onChanged: onToggleSpatialOrbit,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.label,
    required this.value,
    required this.sublabel,
    required this.accent,
  });

  final String label;
  final String value;
  final String sublabel;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AuraColors.surfaceGlass,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AuraColors.surfaceBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 10,
              letterSpacing: 1.5,
              color: AuraColors.textMuted,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w500,
              color: accent,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            sublabel,
            style: const TextStyle(
              fontSize: 11,
              color: AuraColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _CircadianCurvePainter extends CustomPainter {
  const _CircadianCurvePainter({
    required this.wakeHour,
    required this.sleepHour,
    required this.accent,
    required this.now,
  });

  final int wakeHour;
  final int sleepHour;
  final Color accent;
  final DateTime now;

  @override
  void paint(Canvas canvas, Size size) {
    final model = CircadianModel(wakeHour: wakeHour, sleepHour: sleepHour);
    final path = Path();
    final fillPath = Path();
    const int steps = 48;

    for (int i = 0; i <= steps; i++) {
      final double t = i / steps;
      final int hour = (t * 24).floor().clamp(0, 23);
      final int minute = (((t * 24) - hour) * 60).round().clamp(0, 59);
      final snap = model.evaluate(
        DateTime(now.year, now.month, now.day, hour, minute),
      );
      final double x = t * size.width;
      final double y = size.height - (snap.energyIndex * (size.height - 16)) - 8;
      if (i == 0) {
        path.moveTo(x, y);
        fillPath.moveTo(x, size.height);
        fillPath.lineTo(x, y);
      } else {
        path.lineTo(x, y);
        fillPath.lineTo(x, y);
      }
    }
    fillPath.lineTo(size.width, size.height);
    fillPath.close();

    canvas.drawPath(
      fillPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            accent.withValues(alpha: 0.28),
            accent.withValues(alpha: 0.0),
          ],
        ).createShader(Offset.zero & size),
    );

    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..color = accent,
    );

    // Current time marker
    final double nowT = (now.hour + now.minute / 60.0) / 24.0;
    final nowSnap = model.evaluate(now);
    final double markerX = nowT * size.width;
    final double markerY =
        size.height - (nowSnap.energyIndex * (size.height - 16)) - 8;

    canvas.drawCircle(
      Offset(markerX, markerY),
      7,
      Paint()..color = accent.withValues(alpha: 0.35),
    );
    canvas.drawCircle(
      Offset(markerX, markerY),
      3.5,
      Paint()..color = AuraColors.pearlescent,
    );

    // Subtle baseline ticks (00, 06, 12, 18)
    final tickPaint = Paint()
      ..color = AuraColors.textMuted.withValues(alpha: 0.2)
      ..strokeWidth = 1;
    for (final frac in [0.25, 0.5, 0.75]) {
      final x = size.width * frac;
      canvas.drawLine(
        Offset(x, math.max(0, size.height - 8)),
        Offset(x, size.height),
        tickPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CircadianCurvePainter oldDelegate) =>
      oldDelegate.accent != accent ||
      oldDelegate.wakeHour != wakeHour ||
      oldDelegate.sleepHour != sleepHour ||
      oldDelegate.now.minute != now.minute;
}
