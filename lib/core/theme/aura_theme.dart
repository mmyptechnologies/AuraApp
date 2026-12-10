import 'package:flutter/material.dart';
import 'aura_colors.dart';

class AuraTheme {
  const AuraTheme._();

  static ThemeData get dark {
    return ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: AuraColors.obsidian,
      colorScheme: const ColorScheme.dark(
        surface: AuraColors.cosmicDeep,
        primary: AuraColors.lavender,
        secondary: AuraColors.deepIndigo,
        onSurface: AuraColors.textPrimary,
      ),
      textTheme: const TextTheme(
        displayLarge: TextStyle(
          fontSize: 32,
          fontWeight: FontWeight.w300,
          letterSpacing: 12,
          color: AuraColors.pearlescent,
        ),
        headlineSmall: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w400,
          letterSpacing: 1.4,
          color: AuraColors.textPrimary,
        ),
        bodyMedium: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w400,
          letterSpacing: 0.4,
          color: AuraColors.textSecondary,
        ),
        labelSmall: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w500,
          letterSpacing: 1.6,
          color: AuraColors.textMuted,
        ),
      ),
      useMaterial3: true,
    );
  }
}
