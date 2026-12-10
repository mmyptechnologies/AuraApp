import 'package:flutter/material.dart';

/// Core OLED-first color palette derived from the Λ U R Λ brand identity.
class AuraColors {
  const AuraColors._();

  static const Color obsidian = Color(0xFF000000);
  static const Color cosmicDeep = Color(0xFF080612);
  static const Color surfaceGlass = Color(0xA6120E24);
  static const Color surfaceBorder = Color(0x28B89CFF);

  static const Color lavender = Color(0xFFB89CFF);
  static const Color pearlescent = Color(0xFFF5F3FF);
  static const Color deepIndigo = Color(0xFF4C378A);

  static const Color textPrimary = Color(0xE0F5F3FF);
  static const Color textSecondary = Color(0x8CC4B5FD);
  static const Color textMuted = Color(0x55C4B5FD);
}

/// Visual mood palette per sound mode.
class AuraModePalette {
  const AuraModePalette({
    required this.accent,
    required this.secondary,
    required this.glow,
  });

  final Color accent;
  final Color secondary;
  final Color glow;

  static const AuraModePalette focus = AuraModePalette(
    accent: Color(0xFFB89CFF),
    secondary: Color(0xFF6E56CF),
    glow: Color(0xFFE0D4FF),
  );

  static const AuraModePalette sleep = AuraModePalette(
    accent: Color(0xFF7C6BFF),
    secondary: Color(0xFF332366),
    glow: Color(0xFFA99BFF),
  );

  static const AuraModePalette relax = AuraModePalette(
    accent: Color(0xFF93E2D8),
    secondary: Color(0xFF5B4C9E),
    glow: Color(0xFFC8F7F0),
  );

  static const AuraModePalette study = AuraModePalette(
    accent: Color(0xFF9CC5FF),
    secondary: Color(0xFF3E5CB8),
    glow: Color(0xFFD6E8FF),
  );

  static const AuraModePalette recovery = AuraModePalette(
    accent: Color(0xFFD4B2FF),
    secondary: Color(0xFF693B9E),
    glow: Color(0xFFF1E4FF),
  );

  static const AuraModePalette move = AuraModePalette(
    accent: Color(0xFFE68AFF),
    secondary: Color(0xFF9333EA),
    glow: Color(0xFFFAE0FF),
  );
}
