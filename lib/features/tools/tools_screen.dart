import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/models/cleaning_mode.dart';
import '../../core/models/cleaning_record.dart';
import '../../core/models/situation_preset.dart';
import '../../core/services/ad_service.dart';
import '../../core/services/app_providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/section_card.dart';
import 'decibel_meter_sheet.dart';
import 'frequency_generator_card.dart';
import 'speaker_health_sheet.dart';
import 'stereo_test_card.dart';

class ToolsScreen extends ConsumerStatefulWidget {
  const ToolsScreen({super.key});

  @override
  ConsumerState<ToolsScreen> createState() => _ToolsScreenState();
}

class _ToolsScreenState extends ConsumerState<ToolsScreen> {
  String? _runningPresetId;

  Future<void> _runPreset(SituationPreset preset) async {
    final audio = ref.read(audioServiceProvider);
    if (_runningPresetId == preset.id) {
      await audio.stopAudio();
      setState(() => _runningPresetId = null);
      return;
    }

    if (preset.isRewarded) {
      final storage = ref.read(storageServiceProvider);
      if (!storage.isRewardedFeatureUnlocked(preset.id)) {
        final l10n = AppLocalizations.of(context);
        final adService = ref.read(adServiceProvider);
        final ok = await showDialog<bool>(
          context: context,
          builder: (ctx) => ValueListenableBuilder(
            valueListenable: adService.rewardedStatus,
            builder: (context, status, _) {
              final isReady = status == RewardedAdStatus.ready;
              final isLoading = status == RewardedAdStatus.loading;
              return AlertDialog(
                backgroundColor: AppColors.surface,
                shape: RoundedRectangleBorder(borderRadius: AppRadius.xlAll),
                title: Text(preset.title, style: AppTypography.titleLarge),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${l10n.t('watch_ad_unlock')} (${preset.frequencyHint}, ${preset.durationSeconds}s).',
                      style: AppTypography.bodyMedium,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        if (isLoading)
                          const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        else
                          Icon(
                            isReady
                                ? Icons.check_circle_rounded
                                : Icons.info_outline_rounded,
                            size: 16,
                            color: isReady
                                ? AppColors.success
                                : AppColors.warning,
                          ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            isReady
                                ? 'Rewarded ad ready to play'
                                : isLoading
                                    ? 'Loading short ad...'
                                    : 'Ad unavailable offline — tap retry',
                            style: AppTypography.bodySmall,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(ctx).pop(false),
                    child: Text(l10n.t('cancel')),
                  ),
                  ElevatedButton(
                    onPressed: () {
                      if (!isReady) adService.preloadRewarded();
                      Navigator.of(ctx).pop(isReady);
                    },
                    child: Text(isReady ? l10n.t('unlock') : 'Retry'),
                  ),
                ],
              );
            },
          ),
        );
        if (ok != true || !mounted) return;

        final unlocked = await adService.showRewardedUnlock(
          featureId: preset.id,
          onUnlocked: () {
            ref.read(rewardedUnlockTickProvider.notifier).state++;
          },
          onUnavailable: () {
            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Ad is loading or unavailable offline.'),
              ),
            );
          },
        );
        if (!unlocked || !mounted) return;
      }
    }

    final prefs = ref.read(appPreferencesProvider);
    setState(() => _runningPresetId = preset.id);
    await audio.startSweepMode(
      modeId: preset.id,
      durationSeconds: preset.durationSeconds,
      target: SpeakerTarget.bottom,
      vibrate: prefs.hapticEnabled && preset.id != 'earbuds_clean',
    );

    await ref.read(historyProvider.notifier).addRecord(
          CleaningRecord(
            id: DateTime.now().microsecondsSinceEpoch.toString(),
            modeId: preset.id,
            modeTitle: preset.title,
            speakerTarget: 'Main Speaker',
            durationSeconds: preset.durationSeconds,
            completedAtIso: DateTime.now().toIso8601String(),
          ),
        );
  }

  void _openDecibelMeter() {
    ref.read(audioServiceProvider).stopAudio();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const DecibelMeterSheet(),
    );
  }

  void _openHealthCheck() {
    ref.read(audioServiceProvider).stopAudio();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const SpeakerHealthSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final storage = ref.watch(storageServiceProvider);
    ref.watch(rewardedUnlockTickProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
          children: [
            Text(l10n.t('tools_title'), style: AppTypography.headlineMedium),
            const SizedBox(height: 18),

            const FrequencyGeneratorCard(),
            const SizedBox(height: 16),

            const StereoTestCard(),
            const SizedBox(height: 22),

            Text(l10n.t('extras_title'), style: AppTypography.titleLarge),
            const SizedBox(height: 12),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: SectionCard(
                      onTap: _openDecibelMeter,
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: AppColors.surfaceTinted,
                              borderRadius: AppRadius.smAll,
                            ),
                            child: const Icon(
                              Icons.speed_rounded,
                              color: AppColors.primaryDark,
                              size: 22,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            l10n.t('db_meter_title'),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.titleMedium
                                .copyWith(fontSize: 15),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            l10n.t('db_meter_sub'),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: SectionCard(
                      onTap: _openHealthCheck,
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: AppColors.successSoft,
                              borderRadius: AppRadius.smAll,
                            ),
                            child: const Icon(
                              Icons.verified_rounded,
                              color: AppColors.success,
                              size: 22,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            l10n.t('health_check_title'),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.titleMedium
                                .copyWith(fontSize: 15),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            l10n.t('health_check_sub'),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),

            Text(l10n.t('presets_title'), style: AppTypography.titleLarge),
            const SizedBox(height: 12),
            ...SituationPreset.presets.map((preset) {
              final active = _runningPresetId == preset.id;
              final locked = preset.isRewarded &&
                  !storage.isRewardedFeatureUnlocked(preset.id);

              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: SectionCard(
                  highlighted: active,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  onTap: () => _runPreset(preset),
                  child: Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: active
                              ? AppColors.primary
                              : AppColors.surfaceMuted,
                          borderRadius: AppRadius.smAll,
                        ),
                        child: Icon(
                          preset.icon,
                          color: active
                              ? AppColors.inkInverse
                              : AppColors.primaryDark,
                          size: 21,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              preset.title,
                              style: AppTypography.titleMedium.copyWith(
                                fontSize: 15,
                              ),
                            ),
                            Text(
                              preset.subtitle,
                              style: AppTypography.bodySmall,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${preset.frequencyHint}  •  ${preset.durationSeconds}s'
                                  .replaceAll('•', '/'),
                              style: AppTypography.bodySmall.copyWith(
                                color: AppColors.primaryDark,
                                fontWeight: FontWeight.w600,
                                fontFeatures: AppTypography.tabular,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        active
                            ? Icons.stop_rounded
                            : locked
                                ? Icons.lock_outline_rounded
                                : Icons.play_arrow_rounded,
                        color: active
                            ? AppColors.danger
                            : locked
                                ? AppColors.accent
                                : AppColors.primaryDark,
                      ),
                    ],
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}
