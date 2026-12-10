import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../../core/theme/aura_colors.dart';

/// Real-time GPU FragmentShader canvas rendering the Λ U R Λ orb and bottom
/// dotted particle wave mesh, with a clean vector fallback for test/software contexts.
class AuraOrbCanvas extends StatefulWidget {
  const AuraOrbCanvas({
    super.key,
    required this.palette,
    required this.isPlaying,
    required this.sampleRms,
    required this.onTapOrb,
    this.showBottomWave = true,
  });

  final AuraModePalette palette;
  final bool isPlaying;
  final double Function() sampleRms;
  final VoidCallback onTapOrb;
  final bool showBottomWave;

  @override
  State<AuraOrbCanvas> createState() => _AuraOrbCanvasState();
}

class _AuraOrbCanvasState extends State<AuraOrbCanvas>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  ui.FragmentShader? _orbShader;
  ui.FragmentShader? _waveShader;

  double _elapsedSec = 0.0;
  double _smoothedRms = 0.0;
  Duration? _lastTimestamp;

  @override
  void initState() {
    super.initState();
    _loadShaders();
    _ticker = createTicker(_onTick)..start();
  }

  Future<void> _loadShaders() async {
    try {
      final orbProg = await ui.FragmentProgram.fromAsset('shaders/aura_orb.frag');
      final waveProg =
          await ui.FragmentProgram.fromAsset('shaders/particle_wave.frag');
      if (!mounted) return;
      setState(() {
        _orbShader = orbProg.fragmentShader();
        _waveShader = waveProg.fragmentShader();
      });
    } catch (_) {
      // Fallback CustomPainter handles environments without FragmentProgram support.
    }
  }

  void _onTick(Duration timestamp) {
    final prev = _lastTimestamp;
    _lastTimestamp = timestamp;
    final dt = prev == null
        ? 0.016
        : ((timestamp - prev).inMicroseconds / 1e6).clamp(0.001, 0.05);

    _elapsedSec += dt * (widget.isPlaying ? 1.0 : 0.42);

    final double targetRms =
        widget.isPlaying ? widget.sampleRms().clamp(0.08, 1.0) : 0.03;
    _smoothedRms = _smoothedRms * 0.88 + targetRms * 0.12;

    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _orbShader?.dispose();
    _waveShader?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final double breath = 0.5 + 0.5 * math.sin(_elapsedSec * 2 * math.pi * 0.14);

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: widget.onTapOrb,
      child: CustomPaint(
        painter: _AuraVisualPainter(
          orbShader: _orbShader,
          waveShader: widget.showBottomWave ? _waveShader : null,
          time: _elapsedSec,
          rms: _smoothedRms,
          breath: breath,
          palette: widget.palette,
        ),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _AuraVisualPainter extends CustomPainter {
  const _AuraVisualPainter({
    required this.orbShader,
    required this.waveShader,
    required this.time,
    required this.rms,
    required this.breath,
    required this.palette,
  });

  final ui.FragmentShader? orbShader;
  final ui.FragmentShader? waveShader;
  final double time;
  final double rms;
  final double breath;
  final AuraModePalette palette;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    if (orbShader != null) {
      _paintShaderOrb(canvas, size, orbShader!);
    } else {
      _paintVectorFallback(canvas, size);
    }

    if (waveShader != null) {
      _paintShaderWave(canvas, size, waveShader!);
    }
  }

  void _paintShaderOrb(Canvas canvas, Size size, ui.FragmentShader shader) {
    shader
      ..setFloat(0, size.width)
      ..setFloat(1, size.height)
      ..setFloat(2, time)
      ..setFloat(3, rms)
      ..setFloat(4, breath)
      ..setFloat(5, palette.accent.r)
      ..setFloat(6, palette.accent.g)
      ..setFloat(7, palette.accent.b)
      ..setFloat(8, palette.secondary.r)
      ..setFloat(9, palette.secondary.g)
      ..setFloat(10, palette.secondary.b);

    final paint = Paint()..shader = shader;
    canvas.drawRect(Offset.zero & size, paint);
  }

  void _paintShaderWave(Canvas canvas, Size size, ui.FragmentShader shader) {
    shader
      ..setFloat(0, size.width)
      ..setFloat(1, size.height)
      ..setFloat(2, time)
      ..setFloat(3, rms)
      ..setFloat(4, palette.accent.r)
      ..setFloat(5, palette.accent.g)
      ..setFloat(6, palette.accent.b);

    final paint = Paint()
      ..shader = shader
      ..blendMode = BlendMode.plus;
    canvas.drawRect(Offset.zero & size, paint);
  }

  void _paintVectorFallback(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) * 0.28 * (1 + 0.03 * breath);

    final haloPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          palette.secondary.withValues(alpha: 0.28),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(center: center, radius: radius * 1.6));
    canvas.drawCircle(center, radius * 1.6, haloPaint);

    final rimPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..shader = SweepGradient(
        startAngle: 0,
        endAngle: math.pi * 2,
        colors: [
          palette.glow.withValues(alpha: 0.85),
          palette.accent.withValues(alpha: 0.2),
          palette.secondary.withValues(alpha: 0.1),
          palette.glow.withValues(alpha: 0.85),
        ],
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawCircle(center, radius, rimPaint);

    final wavePath = Path();
    const int steps = 64;
    for (int i = 0; i <= steps; i++) {
      final t = i / steps;
      final x = center.dx + (t - 0.5) * radius * 2.5;
      final envelope = math.sin(t * math.pi);
      final y = center.dy +
          math.sin(t * math.pi * 2.2 - time * 1.5) *
              radius *
              (0.18 + 0.12 * rms) *
              envelope;
      if (i == 0) {
        wavePath.moveTo(x, y);
      } else {
        wavePath.lineTo(x, y);
      }
    }

    canvas.drawPath(
      wavePath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.2
        ..color = palette.glow.withValues(alpha: 0.9)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
  }

  @override
  bool shouldRepaint(covariant _AuraVisualPainter oldDelegate) =>
      oldDelegate.time != time ||
      oldDelegate.rms != rms ||
      oldDelegate.breath != breath ||
      oldDelegate.palette != palette ||
      oldDelegate.orbShader != orbShader ||
      oldDelegate.waveShader != waveShader;
}
