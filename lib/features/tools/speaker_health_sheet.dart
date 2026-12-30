import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models/cleaning_mode.dart';
import '../../core/services/app_providers.dart';
import '../../core/services/audio_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';

/// Guided Speaker Health Quick Check playing calibrated test tones
/// paired with a user feedback checklist.
class SpeakerHealthSheet extends ConsumerStatefulWidget {
  const SpeakerHealthSheet({super.key});

  @override
  ConsumerState<SpeakerHealthSheet> createState() => _SpeakerHealthSheetState();
}

class _CheckItem {
  const _CheckItem({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.hz,
  });

  final String id;
  final String title;
  final String subtitle;
  final double hz;
}

class _SpeakerHealthSheetState extends ConsumerState<SpeakerHealthSheet> {
  static const List<_CheckItem> _items = [
    _CheckItem(
      id: 'bass',
      title: 'Low bass response',
      subtitle: 'Should sound warm & steady without rattling',
      hz: 120,
    ),
    _CheckItem(
      id: 'mid',
      title: 'Voice clarity mid-tone',
      subtitle: 'Should sound crisp, centered, and clear',
      hz: 600,
    ),
    _CheckItem(
      id: 'high',
      title: 'High-frequency chime',
      subtitle: 'Should be clean with no muffled crackle',
      hz: 3200,
    ),
  ];

  final Map<String, bool> _checked = {};
  String? _playingId;
  late final AudioService _audioService;

  @override
  void initState() {
    super.initState();
    _audioService = ref.read(audioServiceProvider);
  }

  Future<void> _playCheckTone(_CheckItem item) async {
    final audio = _audioService;
    if (_playingId == item.id) {
      await audio.stopAudio();
      setState(() => _playingId = null);
      return;
    }
    setState(() => _playingId = item.id);
    await audio.startManualTone(
      frequency: item.hz,
      waveform: WaveformType.sine,
      channel: 'both',
      target: SpeakerTarget.bottom,
      vibrate: false,
    );
  }

  @override
  void dispose() {
    _audioService.stopAudio();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final passedCount = _checked.values.where((v) => v).length;
    final allPassed = passedCount == _items.length;

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.borderStrong,
                borderRadius: AppRadius.pillAll,
              ),
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Speaker Health Check',
                  style: AppTypography.titleLarge,
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: allPassed
                      ? AppColors.successSoft
                      : AppColors.surfaceTinted,
                  borderRadius: AppRadius.pillAll,
                ),
                child: Text(
                  '$passedCount / ${_items.length}',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    fontFeatures: AppTypography.tabular,
                    color: allPassed
                        ? AppColors.success
                        : AppColors.primaryDark,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Play each calibrated tone and tick off what sounds clear.',
            style: AppTypography.bodySmall,
          ),
          const SizedBox(height: 16),
          ..._items.map((item) {
            final isPlaying = _playingId == item.id;
            final isChecked = _checked[item.id] == true;
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: AppRadius.mdAll,
                  border: Border.all(
                    color: isPlaying ? AppColors.primary : AppColors.border,
                  ),
                ),
                child: Row(
                  children: [
                    Checkbox(
                      value: isChecked,
                      activeColor: AppColors.success,
                      onChanged: (val) {
                        setState(() => _checked[item.id] = val ?? false);
                      },
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${item.title} (${item.hz.round()} Hz)',
                            style: AppTypography.bodyMedium.copyWith(
                              color: AppColors.inkPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            item.subtitle,
                            style: AppTypography.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => _playCheckTone(item),
                      icon: Icon(
                        isPlaying
                            ? Icons.stop_circle_rounded
                            : Icons.play_circle_fill_rounded,
                        color: isPlaying ? AppColors.danger : AppColors.primary,
                        size: 32,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: allPassed
                  ? AppColors.successSoft
                  : AppColors.surfaceMuted,
              borderRadius: AppRadius.mdAll,
            ),
            child: Text(
              allPassed
                  ? 'Great! All speaker bands sound healthy and balanced.'
                  : 'If any tone sounds distorted or muffled, run Deep Clean once more.',
              style: AppTypography.bodySmall.copyWith(
                color: allPassed
                    ? AppColors.success
                    : AppColors.inkSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    ),
  );
  }
}
