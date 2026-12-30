import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';

/// Refined Teal-Ocean → Deep Cobalt gradient primary button with scale-on-tap
/// micro-animation and subtle haptic feedback.
class GradientButton extends StatefulWidget {
  const GradientButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.gradient = AppGradients.brand,
    this.height = 54,
    this.enableHaptics = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Gradient gradient;
  final double height;
  final bool enableHaptics;

  @override
  State<GradientButton> createState() => _GradientButtonState();
}

class _GradientButtonState extends State<GradientButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;

    return AnimatedScale(
      scale: _pressed && enabled ? 0.97 : 1.0,
      duration: const Duration(milliseconds: 110),
      curve: Curves.easeOutCubic,
      child: Container(
        height: widget.height,
        decoration: BoxDecoration(
          gradient: enabled ? widget.gradient : null,
          color: enabled ? null : AppColors.border,
          borderRadius: AppRadius.mdAll,
          boxShadow: enabled && widget.gradient == AppGradients.brand
              ? AppShadows.brandButton
              : AppShadows.card,
        ),
        child: Material(
          type: MaterialType.transparency,
          borderRadius: AppRadius.mdAll,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: enabled
                ? () {
                    if (widget.enableHaptics) {
                      HapticFeedback.lightImpact();
                    }
                    widget.onPressed?.call();
                  }
                : null,
            onHighlightChanged: (v) {
              if (_pressed != v) setState(() => _pressed = v);
            },
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (widget.icon != null) ...[
                      Icon(
                        widget.icon,
                        size: 21,
                        color: enabled
                            ? AppColors.inkInverse
                            : AppColors.inkTertiary,
                      ),
                      const SizedBox(width: 8),
                    ],
                    Flexible(
                      child: Text(
                        widget.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.labelButton.copyWith(
                          color: enabled
                              ? AppColors.inkInverse
                              : AppColors.inkTertiary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Cohesive soft-gradient rounded icon badge for cards and list tiles.
class GradientIconBadge extends StatelessWidget {
  const GradientIconBadge({
    super.key,
    required this.icon,
    this.size = 42,
    this.iconSize = 21,
    this.active = false,
    this.tintGradient = AppGradients.softTint,
    this.iconColor = AppColors.primaryDark,
  });

  final IconData icon;
  final double size;
  final double iconSize;
  final bool active;
  final Gradient tintGradient;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: active ? AppGradients.brand : tintGradient,
        borderRadius: BorderRadius.circular(size * 0.30),
        border: Border.all(
          color: active
              ? Colors.transparent
              : AppColors.primary.withValues(alpha: 0.14),
        ),
      ),
      child: Icon(
        icon,
        size: iconSize,
        color: active ? AppColors.inkInverse : iconColor,
      ),
    );
  }
}
