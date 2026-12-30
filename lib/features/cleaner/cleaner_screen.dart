import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/models/cleaning_mode.dart';
import '../../core/models/cleaning_record.dart';
import '../../core/services/ad_service.dart';
import '../../core/services/app_providers.dart';
import '../../core/services/audio_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/acoustic_wave_ring.dart';
import '../../core/widgets/section_card.dart';

class CleanerScreen extends ConsumerStatefulWidget {
  const CleanerScreen({super.key});

  @override
  ConsumerState<CleanerScreen> createState() => _CleanerScreenState();
}

class _CleanerScreenState extends ConsumerState<CleanerScreen> {
  SpeakerTarget _target = SpeakerTarget.bottom;
  CleaningMode _selectedMode = CleaningMode.waterEject;
  VolumeStatus _volume = const VolumeStatus(
    current: 12,
    max: 15,
    percent: 80,
    isOptimal: true,
  );
  StreamSubscription<AudioTelemetry>? _telemetrySub;

  bool _isCleaning = false;
  double _progress = 0.0;
  double _frequency = 165.0;
  double _amplitude = 0.0;
  int _remainingSec = 30;
  bool _completionDialogOpen = false;

  @override
  void initState() {
    super.initState();
    _refreshVolume();
    _telemetrySub = ref.read(audioServiceProvider).audioStream.listen(
          _onAudioEvent,
        );
  }

  Future<void> _refreshVolume() async {
    final status = await ref.read(audioServiceProvider).getVolumeStatus();
    if (mounted) {
      setState(() => _volume = status);
    }
  }

  void _onAudioEvent(AudioTelemetry event) {
    if (!mounted) return;
    // Ignore events from Tools screen manual/stereo modes
    final matchesMode = CleaningMode.values.any((m) => m.id == event.mode);
    if (!matchesMode) return;

    if (event.completedEvent) {
      setState(() {
        _isCleaning = false;
        _progress = 1.0;
        _amplitude = 0.0;
        _remainingSec = 0;
      });
      _handleCleaningCompleted(event.mode, event.durationSeconds);
      return;
    }

    final remaining = (event.durationSeconds - event.elapsedSeconds)
        .ceil()
        .clamp(0, event.durationSeconds);

    setState(() {
      _isCleaning = event.isPlaying;
      _frequency = event.frequency;
      _progress = event.progress;
      _amplitude = event.amplitude;
      _remainingSec = event.isPlaying ? remaining : _selectedMode.durationSeconds;
    });
  }

  Future<void> _handleCleaningCompleted(String modeId, int durationSec) async {
    if (_completionDialogOpen || !mounted) return;
    _completionDialogOpen = true;

    final l10n = AppLocalizations.of(context);
    final mode = CleaningMode.fromId(modeId);

    // Record session in persistent history
    await ref.read(historyProvider.notifier).addRecord(
          CleaningRecord(
            id: DateTime.now().microsecondsSinceEpoch.toString(),
            modeId: mode.id,
            modeTitle: l10n.t(mode.titleKey),
            speakerTarget: _target == SpeakerTarget.bottom
                ? l10n.t('speaker_bottom')
                : l10n.t('speaker_top'),
            durationSeconds: durationSec,
            completedAtIso: DateTime.now().toIso8601String(),
          ),
        );

    if (!mounted) return;

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: AppRadius.xlAll),
        contentPadding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: AppRadius.lgAll,
              child: Image.asset(
                'assets/images/clean_success.png',
                width: 148,
                height: 148,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              l10n.t('clean_complete_title'),
              textAlign: TextAlign.center,
              style: AppTypography.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              l10n.t('clean_complete_body'),
              textAlign: TextAlign.center,
              style: AppTypography.bodyMedium,
            ),
          ],
        ),
        actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        actions: [
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    _startCleaning();
                  },
                  child: Text(l10n.t('run_again')),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: Text(l10n.t('done')),
                ),
              ),
            ],
          ),
        ],
      ),
    );

    _completionDialogOpen = false;
    if (mounted) {
      setState(() {
        _progress = 0.0;
        _remainingSec = _selectedMode.durationSeconds;
      });
    }
    // Strictly frequency-capped interstitial AFTER session completes
    await ref.read(adServiceProvider).maybeShowInterstitialAfterCleaning();
  }

  Future<void> _toggleCleaning() async {
    if (_isCleaning) {
      await ref.read(audioServiceProvider).stopAudio();
      if (mounted) {
        setState(() {
          _isCleaning = false;
          _progress = 0.0;
          _amplitude = 0.0;
          _remainingSec = _selectedMode.durationSeconds;
        });
      }
      return;
    }

    if (_selectedMode.requiresRewardedUnlock) {
      final storage = ref.read(storageServiceProvider);
      if (!storage.isRewardedFeatureUnlocked(_selectedMode.id)) {
        _promptRewardedUnlock(_selectedMode);
        return;
      }
    }

    await _startCleaning();
  }

  Future<void> _startCleaning() async {
    await _refreshVolume();
    final prefs = ref.read(appPreferencesProvider);

    setState(() {
      _isCleaning = true;
      _progress = 0.0;
      _remainingSec = _selectedMode.durationSeconds;
    });

    await ref.read(audioServiceProvider).startSweepMode(
          modeId: _selectedMode.id,
          durationSeconds: _selectedMode.durationSeconds,
          target: _target,
          vibrate: prefs.hapticEnabled,
        );
  }

  Future<void> _promptRewardedUnlock(CleaningMode mode) async {
    final l10n = AppLocalizations.of(context);
    final adService = ref.read(adServiceProvider);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => ValueListenableBuilder(
        valueListenable: adService.rewardedStatus,
        builder: (context, status, _) {
          final isReady = status == RewardedAdStatus.ready;
          final isLoading = status == RewardedAdStatus.loading;
          return AlertDialog(
            backgroundColor: AppColors.surface,
            shape: RoundedRectangleBorder(borderRadius: AppRadius.xlAll),
            title: Text(l10n.t(mode.titleKey), style: AppTypography.titleLarge),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${l10n.t('watch_ad_unlock')} (${mode.freqRangeLabel}, ${mode.durationSeconds}s).',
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
                        color: isReady ? AppColors.success : AppColors.warning,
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
                  if (!isReady) {
                    adService.preloadRewarded();
                  }
                  Navigator.of(ctx).pop(isReady);
                },
                child: Text(isReady ? l10n.t('unlock') : 'Retry'),
              ),
            ],
          );
        },
      ),
    );
    if (confirmed != true || !mounted) return;

    await adService.showRewardedUnlock(
      featureId: mode.id,
      onUnlocked: () {
        ref.read(rewardedUnlockTickProvider.notifier).state++;
        if (mounted) {
          _startCleaning();
        }
      },
      onUnavailable: () {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Ad is loading or unavailable offline. Try again in a moment.',
            ),
          ),
        );
      },
    );
  }

  Future<void> _boostVolume() async {
    await ref.read(audioServiceProvider).setOptimalVolume();
    await _refreshVolume();
  }

  @override
  void dispose() {
    _telemetrySub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final prefs = ref.watch(appPreferencesProvider);
    final storage = ref.watch(storageServiceProvider);
    ref.watch(rewardedUnlockTickProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
          children: [
            // Header row
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.t('app_name'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.headlineMedium,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        l10n.t('app_tagline'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.bodySmall,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                InkWell(
                  borderRadius: AppRadius.pillAll,
                  onTap: _boostVolume,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: _volume.isOptimal
                          ? AppColors.successSoft
                          : AppColors.warningSoft,
                      borderRadius: AppRadius.pillAll,
                      border: Border.all(
                        color: _volume.isOptimal
                            ? AppColors.success.withValues(alpha: 0.35)
                            : AppColors.warning.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          _volume.isOptimal
                              ? Icons.volume_up_rounded
                              : Icons.volume_down_rounded,
                          size: 16,
                          color: _volume.isOptimal
                              ? AppColors.success
                              : AppColors.warning,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '${_volume.percent}%',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            fontFeatures: AppTypography.tabular,
                            color: _volume.isOptimal
                                ? AppColors.success
                                : AppColors.warning,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Top Earpiece vs Bottom Main Speaker segmented switcher
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: AppColors.surfaceMuted,
                borderRadius: AppRadius.mdAll,
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  _SpeakerSegment(
                    label: l10n.t('speaker_bottom'),
                    icon: Icons.speaker_rounded,
                    selected: _target == SpeakerTarget.bottom,
                    onTap: () {
                      if (_isCleaning) return;
                      setState(() => _target = SpeakerTarget.bottom);
                    },
                  ),
                  _SpeakerSegment(
                    label: l10n.t('speaker_top'),
                    icon: Icons.hearing_rounded,
                    selected: _target == SpeakerTarget.top,
                    onTap: () {
                      if (_isCleaning) return;
                      setState(() => _target = SpeakerTarget.top);
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Authored centerpiece wave ring
            Center(
              child: AcousticWaveRing(
                isActive: _isCleaning,
                progress: _progress,
                frequencyHz: _isCleaning
                    ? _frequency
                    : (_selectedMode == CleaningMode.dustRemove ? 420 : 165),
                amplitude: _amplitude,
                statusLabel: _isCleaning
                    ? '${_remainingSec}s remaining'
                    : l10n.t(_selectedMode.titleKey),
                actionLabel: _isCleaning
                    ? l10n.t('stop_clean')
                    : l10n.t('start_clean'),
                onTap: _toggleCleaning,
              ),
            ),
            const SizedBox(height: 20),

            // Primary action button
            ElevatedButton.icon(
              onPressed: _toggleCleaning,
              style: ElevatedButton.styleFrom(
                backgroundColor:
                    _isCleaning ? AppColors.danger : AppColors.primary,
                minimumSize: const Size.fromHeight(54),
              ),
              icon: Icon(
                _isCleaning ? Icons.stop_rounded : Icons.play_arrow_rounded,
                size: 22,
              ),
              label: Text(
                _isCleaning ? l10n.t('stop_clean') : l10n.t('start_clean'),
              ),
            ),

            // Sound safety warning card (controlled from Settings)
            if (prefs.safetyWarningEnabled) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surfaceTinted.withValues(alpha: 0.55),
                  borderRadius: AppRadius.mdAll,
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.screen_rotation_alt_rounded,
                      color: AppColors.primaryDark,
                      size: 20,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.t('safety_title'),
                            style: AppTypography.bodyMedium.copyWith(
                              color: AppColors.inkPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            l10n.t('safety_body'),
                            style: AppTypography.bodySmall.copyWith(
                              color: AppColors.inkSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (!_volume.isOptimal) ...[
                      const SizedBox(width: 8),
                      TextButton(
                        onPressed: _boostVolume,
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: Text(l10n.t('volume_boost')),
                      ),
                    ],
                  ],
                ),
              ),
            ],
            const SizedBox(height: 20),

            // Mode selector grid (flat cards, single border, no nested boxes)
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: CleaningMode.values.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                mainAxisExtent: 120,
              ),
              itemBuilder: (context, index) {
                final mode = CleaningMode.values[index];
                final isSelected = _selectedMode == mode;
                final isLocked = mode.requiresRewardedUnlock &&
                    !storage.isRewardedFeatureUnlocked(mode.id);

                return SectionCard(
                  highlighted: isSelected,
                  padding: const EdgeInsets.all(14),
                  onTap: () {
                    if (_isCleaning) return;
                    setState(() {
                      _selectedMode = mode;
                      _remainingSec = mode.durationSeconds;
                    });
                  },
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Icon(
                            mode.icon,
                            size: 22,
                            color: isSelected
                                ? AppColors.primaryDark
                                : AppColors.primary,
                          ),
                          const Spacer(),
                          if (isLocked)
                            const Icon(
                              Icons.lock_outline_rounded,
                              size: 16,
                              color: AppColors.accent,
                            )
                          else
                            Text(
                              '${mode.durationSeconds}s',
                              style: AppTypography.bodySmall.copyWith(
                                fontFeatures: AppTypography.tabular,
                                color: isSelected
                                    ? AppColors.primaryDark
                                    : AppColors.inkTertiary,
                              ),
                            ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.t(mode.titleKey),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.titleMedium.copyWith(
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            mode.freqRangeLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.bodySmall.copyWith(
                              fontFeatures: AppTypography.tabular,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _SpeakerSegment extends StatelessWidget {
  const _SpeakerSegment({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 10),
          decoration: BoxDecoration(
            color: selected ? AppColors.surface : Colors.transparent,
            borderRadius: AppRadius.smAll,
            boxShadow: selected ? AppShadows.card : const [],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 18,
                color: selected ? AppColors.primaryDark : AppColors.inkTertiary,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    color:
                        selected ? AppColors.inkPrimary : AppColors.inkTertiary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
