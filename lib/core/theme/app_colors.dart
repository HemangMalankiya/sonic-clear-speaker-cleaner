import 'package:material_ui/material_ui.dart';

/// Centralized color tokens for SonicClear's clean light-mode palette.
/// No literal hex colors should be scattered inside feature widgets.
class AppColors {
  const AppColors._();

  // Surfaces & canvas
  static const Color background = Color(0xFFF8FAFC);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceMuted = Color(0xFFF1F5F9);
  static const Color surfaceTinted = Color(0xFFE0F2FE);
  static const Color border = Color(0xFFE2E8F0);
  static const Color borderStrong = Color(0xFFCBD5E1);

  // Brand & acoustic accents
  static const Color primary = Color(0xFF0EA5E9); // Aqua Blue
  static const Color primaryDark = Color(0xFF0284C7);
  static const Color primarySoft = Color(0xFFBAE6FD);
  static const Color accent = Color(0xFF2563EB); // Cobalt
  static const Color accentSoft = Color(0xFFDBEAFE);

  // Typography ink (WCAG AA compliant contrast on white/#F8FAFC)
  static const Color inkPrimary = Color(0xFF0F172A);
  static const Color inkSecondary = Color(0xFF475569);
  static const Color inkTertiary = Color(0xFF64748B);
  static const Color inkInverse = Color(0xFFFFFFFF);

  // Semantic feedback
  static const Color success = Color(0xFF059669);
  static const Color successSoft = Color(0xFFD1FAE5);
  static const Color warning = Color(0xFFD97706);
  static const Color warningSoft = Color(0xFFFEF3C7);
  static const Color danger = Color(0xFFDC2626);
  static const Color dangerSoft = Color(0xFFFEE2E2);

  // Subtle offset shadow tint
  static const Color shadow = Color(0x140F172A);
}
