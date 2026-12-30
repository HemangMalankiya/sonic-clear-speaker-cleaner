import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../core/services/app_providers.dart';
import '../../core/services/audio_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';

/// Modal bottom sheet with real-time native AudioRecord Decibel (dB) Sound Meter
/// and clear microphone permission rationale.
class DecibelMeterSheet extends ConsumerStatefulWidget {
  const DecibelMeterSheet({super.key});

  @override
  ConsumerState<DecibelMeterSheet> createState() => _DecibelMeterSheetState();
}

class _DecibelMeterSheetState extends ConsumerState<DecibelMeterSheet> {
  StreamSubscription<DecibelReading>? _sub;
  DecibelReading _reading = const DecibelReading();
  bool _running = false;
  String? _statusMessage;
  late final AudioService _audioService;

  @override
  void initState() {
    super.initState();
    _audioService = ref.read(audioServiceProvider);
  }

  Future<void> _toggleMeter() async {
    final audio = _audioService;
    if (_running) {
      await audio.stopDecibelMeter();
      await _sub?.cancel();
      _sub = null;
      if (mounted) setState(() => _running = false);
      return;
    }

    final granted = await _ensureMicPermission();
    if (!granted || !mounted) return;

    _sub = audio.meterStream.listen(
      (event) {
        if (mounted) setState(() => _reading = event);
      },
      onError: (Object err) {
        if (mounted) {
          setState(() {
            _statusMessage = 'Microphone unavailable: $err';
            _running = false;
          });
        }
      },
    );

    final started = await audio.startDecibelMeter();
    if (!mounted) return;
    setState(() {
      _running = started;
      _statusMessage = started ? null : 'Could not start microphone recorder.';
    });
  }

  Future<bool> _ensureMicPermission() async {
    final status = await Permission.microphone.status;
    if (status.isGranted) return true;

    if (!mounted) return false;
    final proceed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: AppRadius.xlAll),
        title: const Text('Microphone access'),
        content: const Text(
          'SonicClear needs microphone access solely to measure ambient sound levels (dB) in real time. Audio is never recorded or uploaded.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Not now'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Allow'),
          ),
        ],
      ),
    );
    if (proceed != true) return false;

    final result = await Permission.microphone.request();
    if (!result.isGranted && mounted) {
      setState(() {
        _statusMessage =
            'Microphone permission denied. Enable it in Android Settings to use the dB meter.';
      });
      return false;
    }
    return result.isGranted;
  }

  String _describeNoiseLevel(double db) {
    if (db < 35) return 'Quiet room';
    if (db < 55) return 'Normal indoor';
    if (db < 72) return 'Moderate conversation';
    if (db < 88) return 'Loud traffic / speaker';
    return 'Very loud — protect ears';
  }

  @override
  void dispose() {
    _sub?.cancel();
    _audioService.stopDecibelMeter();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final db = _reading.db;
    final progress = ((db - 20) / 95).clamp(0.0, 1.0);
    final levelColor = db >= 85
        ? AppColors.danger
        : db >= 68
            ? AppColors.warning
            : AppColors.primary;

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.borderStrong,
              borderRadius: AppRadius.pillAll,
            ),
          ),
          const SizedBox(height: 18),
          Text('Decibel (dB) Meter', style: AppTypography.titleLarge),
          const SizedBox(height: 4),
          Text(
            _running ? _describeNoiseLevel(db) : 'Tap Start to measure sound',
            style: AppTypography.bodySmall,
          ),
          const SizedBox(height: 22),

          // Live meter display
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                _running ? db.toStringAsFixed(1) : '--.-',
                style: AppTypography.metricLarge.copyWith(
                  fontSize: 48,
                  color: _running ? levelColor : AppColors.inkPrimary,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                'dB',
                style: AppTypography.titleLarge.copyWith(
                  color: AppColors.inkTertiary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: AppRadius.pillAll,
            child: LinearProgressIndicator(
              value: _running ? progress : 0,
              minHeight: 12,
              backgroundColor: AppColors.surfaceMuted,
              valueColor: AlwaysStoppedAnimation<Color>(levelColor),
            ),
          ),
          const SizedBox(height: 18),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _StatPill(
                label: 'Min',
                value: _running ? '${_reading.min.round()} dB' : '--',
              ),
              _StatPill(
                label: 'Avg',
                value: _running ? '${_reading.avg.round()} dB' : '--',
              ),
              _StatPill(
                label: 'Max',
                value: _running ? '${_reading.max.round()} dB' : '--',
              ),
            ],
          ),

          if (_statusMessage != null) ...[
            const SizedBox(height: 12),
            Text(
              _statusMessage!,
              textAlign: TextAlign.center,
              style: AppTypography.bodySmall.copyWith(color: AppColors.danger),
            ),
          ],

          const SizedBox(height: 22),
          ElevatedButton.icon(
            onPressed: _toggleMeter,
            style: ElevatedButton.styleFrom(
              backgroundColor: _running ? AppColors.danger : AppColors.primary,
            ),
            icon: Icon(_running ? Icons.stop_rounded : Icons.mic_rounded),
            label: Text(_running ? 'Stop Meter' : 'Start Meter'),
          ),
        ],
      ),
    ),
  );
  }
}

class _StatPill extends StatelessWidget {
  const _StatPill({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(label, style: AppTypography.bodySmall),
        const SizedBox(height: 2),
        Text(
          value,
          style: AppTypography.titleMedium.copyWith(
            fontFeatures: AppTypography.tabular,
          ),
        ),
      ],
    );
  }
}
