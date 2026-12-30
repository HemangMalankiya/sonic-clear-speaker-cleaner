import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// Modern flat elevated white card (20dp radius) with optional subtle scale-on-tap
/// micro-animation, soft gradient tint when highlighted, and crisp 1px border.
class SectionCard extends StatefulWidget {
  const SectionCard({
    super.key,
    required this.child,
    this.padding = AppSpacing.cardPadding,
    this.onTap,
    this.highlighted = false,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final bool highlighted;

  @override
  State<SectionCard> createState() => _SectionCardState();
}

class _SectionCardState extends State<SectionCard> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (widget.onTap == null || _pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final decoration = BoxDecoration(
      color: widget.highlighted ? null : AppColors.surface,
      gradient: widget.highlighted ? AppGradients.softTint : null,
      borderRadius: AppRadius.lgAll,
      border: Border.all(
        color: widget.highlighted ? AppColors.primary : AppColors.border,
        width: widget.highlighted ? 1.5 : 1,
      ),
      boxShadow: AppShadows.card,
    );

    final content = AnimatedScale(
      scale: _pressed ? 0.975 : 1.0,
      duration: const Duration(milliseconds: 120),
      curve: Curves.easeOutCubic,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        decoration: decoration,
        child: Material(
          type: MaterialType.transparency,
          borderRadius: AppRadius.lgAll,
          clipBehavior: Clip.antiAlias,
          child: widget.onTap != null
              ? InkWell(
                  onTap: widget.onTap,
                  onHighlightChanged: _setPressed,
                  borderRadius: AppRadius.lgAll,
                  child: Padding(
                    padding: widget.padding,
                    child: widget.child,
                  ),
                )
              : Padding(
                  padding: widget.padding,
                  child: widget.child,
                ),
        ),
      ),
    );

    return content;
  }
}
