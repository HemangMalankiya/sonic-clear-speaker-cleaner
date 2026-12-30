import 'package:material_ui/material_ui.dart';

/// Consistent spacing, radius, and ultra-soft ambient shadow tokens.
class AppSpacing {
  const AppSpacing._();

  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double xxl = 32;
  static const double xxxl = 48;

  /// Generous scroll bottom clearance so content never hides behind the compact
  /// banner ad + floating pill nav bar dock.
  static const double floatingNavClearance = 158;

  static const EdgeInsets screenPadding = EdgeInsets.symmetric(horizontal: 20);
  static const EdgeInsets cardPadding = EdgeInsets.all(16);
  static const EdgeInsets cardPaddingLarge = EdgeInsets.all(20);
}

class AppRadius {
  const AppRadius._();

  static const double icon = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20; // Modern interactive cards
  static const double xl = 24;
  static const double dock = 30; // Floating bottom pill bar
  static const double pill = 999;

  static BorderRadius get iconAll => BorderRadius.circular(icon);
  static BorderRadius get smAll => BorderRadius.circular(sm);
  static BorderRadius get mdAll => BorderRadius.circular(md);
  static BorderRadius get lgAll => BorderRadius.circular(lg);
  static BorderRadius get xlAll => BorderRadius.circular(xl);
  static BorderRadius get dockAll => BorderRadius.circular(dock);
  static BorderRadius get pillAll => BorderRadius.circular(pill);
}

class AppShadows {
  const AppShadows._();

  /// Ultra-soft ambient card shadow.
  static List<BoxShadow> get card => const [
        BoxShadow(
          color: Color(0x0A0F172A),
          blurRadius: 16,
          offset: Offset(0, 6),
        ),
        BoxShadow(
          color: Color(0x050891B2),
          blurRadius: 6,
          offset: Offset(0, 2),
        ),
      ];

  /// Subtle floating dock elevation shadow.
  static List<BoxShadow> get floatingDock => const [
        BoxShadow(
          color: Color(0x140F172A),
          blurRadius: 28,
          offset: Offset(0, 10),
        ),
        BoxShadow(
          color: Color(0x0D0891B2),
          blurRadius: 10,
          offset: Offset(0, 4),
        ),
      ];

  /// Soft brand glow under primary gradient CTA button.
  static List<BoxShadow> get brandButton => const [
        BoxShadow(
          color: Color(0x2E0891B2),
          blurRadius: 18,
          offset: Offset(0, 8),
        ),
      ];
}
