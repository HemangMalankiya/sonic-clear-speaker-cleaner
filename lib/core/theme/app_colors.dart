import 'package:material_ui/material_ui.dart';

/// Refined acoustic-inspired color system for SonicClear.
/// Soft Teal-Ocean (#0891B2) → Deep Cobalt (#1D4ED8) with cool-white surfaces.
class AppColors {
  const AppColors._();

  // Surfaces & canvas
  static const Color background = Color(0xFFF6F9FC);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceMuted = Color(0xFFF1F5F9);
  static const Color surfaceTinted = Color(0xFFE0F2FE);
  static const Color surfaceIndigoTint = Color(0xFFEEF2FF);
  static const Color border = Color(0xFFE2E8F0);
  static const Color borderStrong = Color(0xFFCBD5E1);

  // Brand acoustic gradient anchors
  static const Color primary = Color(0xFF0891B2); // Soft Teal-Ocean
  static const Color primaryDark = Color(0xFF0E7490);
  static const Color primarySoft = Color(0xFFCFFAFE);
  static const Color accent = Color(0xFF1D4ED8); // Deep Cobalt
  static const Color accentSoft = Color(0xFFE0E7FF);

  // Typography ink (WCAG AA compliant contrast on white / #F6F9FC)
  static const Color inkPrimary = Color(0xFF0F172A); // Deep Slate
  static const Color inkSecondary = Color(0xFF475569); // Muted Slate
  static const Color inkTertiary = Color(0xFF64748B);
  static const Color inkInverse = Color(0xFFFFFFFF);

  // Status accents
  static const Color success = Color(0xFF10B981); // Mint Emerald
  static const Color successDark = Color(0xFF047857);
  static const Color successSoft = Color(0xFFD1FAE5);
  static const Color warning = Color(0xFFF59E0B); // Warm Amber
  static const Color warningDark = Color(0xFFB45309);
  static const Color warningSoft = Color(0xFFFEF3C7);
  static const Color danger = Color(0xFFDC2626);
  static const Color dangerSoft = Color(0xFFFEE2E2);

  // Ultra-soft ambient shadow tint
  static const Color shadow = Color(0x0D0F172A);
}

class AppGradients {
  const AppGradients._();

  /// Primary brand gradient: Soft Teal-Ocean → Deep Cobalt.
  static const LinearGradient brand = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [AppColors.primary, AppColors.accent],
  );

  /// Subtle active pill/card tint: Cyan tint → Soft Indigo tint.
  static const LinearGradient softTint = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [AppColors.surfaceTinted, AppColors.surfaceIndigoTint],
  );

  /// Clean mint emerald status gradient for ready/success badges.
  static const LinearGradient emerald = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF10B981), Color(0xFF059669)],
  );

  /// Subtle destructive/stop button gradient.
  static const LinearGradient stop = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFEF4444), Color(0xFFDC2626)],
  );
}
