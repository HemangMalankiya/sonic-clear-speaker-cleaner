import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/services/app_providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/section_card.dart';

class StereoTestCard extends ConsumerStatefulWidget {
  const StereoTestCard({super.key});

  @override
  ConsumerState<StereoTestCard> createState() => _StereoTestCardState();
}

class _StereoTestCardState extends ConsumerState<StereoTestCard> {
  String? _activeChannel;

  Future<void> _testChannel(String channel) async {
    setState(() => _activeChannel = channel);
    await ref.read(audioServiceProvider).startStereoTest(
          channel: channel,
          frequency: channel == 'left'
              ? 392.0
              : channel == 'right'
                  ? 523.25
                  : 440.0,
        );
    await Future<void>.delayed(const Duration(seconds: 3));
    if (!mounted) return;
    if (_activeChannel == channel) {
      setState(() => _activeChannel = null);
    }
    await ref.read(adServiceProvider).maybeShowInterstitialAfterTool();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return SectionCard(
      padding: AppSpacing.cardPaddingLarge,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.t('stereo_title'), style: AppTypography.titleLarge),
          const SizedBox(height: 2),
          Text(l10n.t('stereo_sub'), style: AppTypography.bodySmall),
          const SizedBox(height: 16),
          Row(
            children: [
              _StereoButton(
                label: l10n.t('left_channel'),
                tag: 'L',
                active: _activeChannel == 'left',
                onTap: () => _testChannel('left'),
              ),
              const SizedBox(width: 10),
              _StereoButton(
                label: l10n.t('both_channels'),
                tag: 'L+R',
                active: _activeChannel == 'both',
                onTap: () => _testChannel('both'),
              ),
              const SizedBox(width: 10),
              _StereoButton(
                label: l10n.t('right_channel'),
                tag: 'R',
                active: _activeChannel == 'right',
                onTap: () => _testChannel('right'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StereoButton extends StatelessWidget {
  const _StereoButton({
    required this.label,
    required this.tag,
    required this.active,
    required this.onTap,
  });

  final String label;
  final String tag;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        borderRadius: AppRadius.mdAll,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            gradient: active ? AppGradients.brand : null,
            color: active ? null : AppColors.surfaceMuted,
            borderRadius: AppRadius.mdAll,
            border: Border.all(
              color: active ? Colors.transparent : AppColors.border,
            ),
            boxShadow: active ? AppShadows.brandButton : const [],
          ),
          child: Column(
            children: [
              Text(
                tag,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: active ? AppColors.inkInverse : AppColors.inkPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: active
                      ? AppColors.inkInverse.withValues(alpha: 0.9)
                      : AppColors.inkTertiary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
