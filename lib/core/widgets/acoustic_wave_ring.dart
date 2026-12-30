import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

/// Authored acoustic centerpiece: crisp progress ring with animated sine wave ripples.
class AcousticWaveRing extends StatefulWidget {
  const AcousticWaveRing({
    super.key,
    required this.isActive,
    required this.progress,
    required this.frequencyHz,
    required this.amplitude,
    required this.statusLabel,
    required this.onTap,
    required this.actionLabel,
  });

  final bool isActive;
  final double progress;
  final double frequencyHz;
  final double amplitude;
  final String statusLabel;
  final String actionLabel;
  final VoidCallback onTap;

  @override
  State<AcousticWaveRing> createState() => _AcousticWaveRingState();
}

class _AcousticWaveRingState extends State<AcousticWaveRing>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final displayHz = widget.frequencyHz.round();
    final screenWidth = MediaQuery.sizeOf(context).width;
    final size = (screenWidth * 0.64).clamp(210.0, 260.0);
    final innerBase = size * 0.70;

    return GestureDetector(
      onTap: widget.onTap,
      child: Semantics(
        button: true,
        label: widget.actionLabel,
        child: SizedBox(
          width: size,
          height: size,
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              return CustomPaint(
                painter: _WaveRingPainter(
                  phase: _controller.value * 2 * math.pi,
                  progress: widget.progress.clamp(0.0, 1.0),
                  isActive: widget.isActive,
                  amplitude: widget.isActive
                      ? widget.amplitude.clamp(0.25, 1.0)
                      : 0.0,
                ),
                child: Center(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 280),
                    curve: Curves.easeOutCubic,
                    width: widget.isActive ? innerBase - 8 : innerBase,
                    height: widget.isActive ? innerBase - 8 : innerBase,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.surface,
                      border: Border.all(
                        color: widget.isActive
                            ? AppColors.primary
                            : AppColors.border,
                        width: widget.isActive ? 2 : 1.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: widget.isActive
                              ? AppColors.primary.withValues(alpha: 0.16)
                              : AppColors.shadow,
                          blurRadius: widget.isActive ? 24 : 16,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          widget.isActive
                              ? Icons.stop_rounded
                              : Icons.water_drop_rounded,
                          size: 28,
                          color: widget.isActive
                              ? AppColors.danger
                              : AppColors.primary,
                        ),
                        const SizedBox(height: 4),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.baseline,
                            textBaseline: TextBaseline.alphabetic,
                            children: [
                              Text(
                                '$displayHz',
                                style: AppTypography.metricLarge.copyWith(
                                  fontSize: 36,
                                  color: AppColors.inkPrimary,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'Hz',
                                style: AppTypography.titleMedium.copyWith(
                                  color: AppColors.inkTertiary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          widget.statusLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: AppTypography.bodySmall.copyWith(
                            color: widget.isActive
                                ? AppColors.primaryDark
                                : AppColors.inkTertiary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _WaveRingPainter extends CustomPainter {
  _WaveRingPainter({
    required this.phase,
    required this.progress,
    required this.isActive,
    required this.amplitude,
  });

  final double phase;
  final double progress;
  final bool isActive;
  final double amplitude;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final baseRadius = size.width / 2 - 14;

    // Subtle concentric expanding ripples when active
    if (isActive) {
      for (var i = 0; i < 2; i++) {
        final t = ((phase / (2 * math.pi)) + (i * 0.5)) % 1.0;
        final rippleRadius = baseRadius - 8 + (t * 22 * amplitude);
        final alpha = (1.0 - t) * 0.24 * amplitude;
        final ripplePaint = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0
          ..color = AppColors.primary.withValues(alpha: alpha);
        canvas.drawCircle(center, rippleRadius, ripplePaint);
      }
    }

    // Track ring
    final trackPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 9
      ..color = AppColors.surfaceMuted;
    canvas.drawCircle(center, baseRadius, trackPaint);

    // Subtle wavy resonance halo around ring
    if (isActive) {
      final wavePath = Path();
      const steps = 120;
      for (var i = 0; i <= steps; i++) {
        final angle = (i / steps) * 2 * math.pi;
        final wobble =
            math.sin(angle * 8 + phase * 3) * (3.5 * amplitude);
        final r = baseRadius + wobble;
        final x = center.dx + r * math.cos(angle);
        final y = center.dy + r * math.sin(angle);
        if (i == 0) {
          wavePath.moveTo(x, y);
        } else {
          wavePath.lineTo(x, y);
        }
      }
      wavePath.close();
      final wavePaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..color = AppColors.primary.withValues(alpha: 0.42);
      canvas.drawPath(wavePath, wavePaint);
    }

    // Progress arc
    if (progress > 0.005) {
      final rect = Rect.fromCircle(center: center, radius: baseRadius);
      final arcPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 9
        ..strokeCap = StrokeCap.round
        ..shader = const SweepGradient(
          startAngle: -math.pi / 2,
          endAngle: 1.5 * math.pi,
          colors: [AppColors.primary, AppColors.accent, AppColors.primary],
        ).createShader(rect);
      canvas.drawArc(rect, -math.pi / 2, progress * 2 * math.pi, false, arcPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _WaveRingPainter oldDelegate) {
    return oldDelegate.phase != phase ||
        oldDelegate.progress != progress ||
        oldDelegate.isActive != isActive ||
        oldDelegate.amplitude != amplitude;
  }
}
