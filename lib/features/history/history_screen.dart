import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/services/app_providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/banner_ad_slot.dart';
import '../../core/widgets/gradient_button.dart';
import '../../core/widgets/section_card.dart';
import '../../core/widgets/staggered_entrance.dart';

class _WaterRecoveryTip {
  const _WaterRecoveryTip({
    required this.id,
    required this.title,
    required this.detail,
    required this.isDo,
  });

  final String id;
  final String title;
  final String detail;
  final bool isDo;
}

class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({super.key});

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  static const List<_WaterRecoveryTip> _tips = [
    _WaterRecoveryTip(
      id: 'power_off',
      title: 'Turn off immediately & remove case',
      detail: 'Dry the outside thoroughly with a soft lint-free cloth.',
      isDo: true,
    ),
    _WaterRecoveryTip(
      id: 'face_down',
      title: 'Place speaker grille facing down',
      detail: 'Let gravity assist while running the Water Eject acoustic wave.',
      isDo: true,
    ),
    _WaterRecoveryTip(
      id: 'air_dry',
      title: 'Leave in a dry, ventilated spot',
      detail: 'Wait until the charging port is fully dry before plugging in.',
      isDo: true,
    ),
    _WaterRecoveryTip(
      id: 'no_hairdryer',
      title: 'Do NOT use a hairdryer or heat',
      detail: 'High heat can warp waterproof seals and damage speaker coils.',
      isDo: false,
    ),
    _WaterRecoveryTip(
      id: 'no_rice',
      title: 'Do NOT put the phone in rice',
      detail: 'Rice dust and starch clog speaker meshes and charging ports.',
      isDo: false,
    ),
    _WaterRecoveryTip(
      id: 'no_sharp',
      title: 'Do NOT poke grilles with needles',
      detail: 'Sharp objects permanently puncture the acoustic membrane.',
      isDo: false,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final history = ref.watch(historyProvider);
    final prefs = ref.watch(appPreferencesProvider);
    final storage = ref.watch(storageServiceProvider);
    final dateFmt = DateFormat('MMM d, h:mm a');

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            20,
            14,
            20,
            AppSpacing.floatingNavClearance,
          ),
          children: [
            StaggeredEntrance(
              index: 0,
              child: Text(
                l10n.t('history_title'),
                style: AppTypography.headlineMedium,
              ),
            ),
            const SizedBox(height: 16),

            // Weekly smart reminder toggle
            StaggeredEntrance(
              index: 1,
              child: SectionCard(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                child: Row(
                  children: [
                    const GradientIconBadge(
                      icon: Icons.notifications_active_outlined,
                      size: 40,
                      iconSize: 20,
                    ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.t('reminder_title'),
                          style: AppTypography.titleMedium.copyWith(fontSize: 15),
                        ),
                        Text(
                          l10n.t('reminder_sub'),
                          style: AppTypography.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  Switch(
                    value: prefs.weeklyReminderEnabled,
                    onChanged: (val) async {
                      final messenger = ScaffoldMessenger.of(context);
                      await ref
                          .read(appPreferencesProvider.notifier)
                          .setWeeklyReminder(val);
                      if (!mounted) return;
                      messenger.showSnackBar(
                        SnackBar(
                          content: Text(
                            val
                                ? 'Weekly reminder preference saved.'
                                : 'Weekly reminder turned off.',
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
            ),
            const SizedBox(height: 22),

            // Cleaning log header
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.t('history_log_title'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.titleLarge,
                  ),
                ),
                if (history.isNotEmpty)
                  TextButton(
                    onPressed: () =>
                        ref.read(historyProvider.notifier).clearAll(),
                    child: Text(l10n.t('clear_history')),
                  ),
              ],
            ),
            const SizedBox(height: 8),

            if (history.isEmpty)
              SectionCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 28,
                ),
                child: Column(
                  children: [
                    Icon(
                      Icons.graphic_eq_rounded,
                      size: 36,
                      color: AppColors.borderStrong,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      l10n.t('history_empty'),
                      textAlign: TextAlign.center,
                      style: AppTypography.bodyMedium,
                    ),
                  ],
                ),
              )
            else
              ...history.map((record) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: SectionCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: AppColors.surfaceTinted,
                            borderRadius: AppRadius.smAll,
                          ),
                          child: const Icon(
                            Icons.check_circle_outline_rounded,
                            color: AppColors.primaryDark,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                record.modeTitle,
                                style: AppTypography.titleMedium.copyWith(
                                  fontSize: 15,
                                ),
                              ),
                              Text(
                                '${record.speakerTarget}  (${dateFmt.format(record.completedAt)})',
                                style: AppTypography.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        Text(
                          '${record.durationSeconds}s',
                          style: AppTypography.titleMedium.copyWith(
                            fontSize: 14,
                            color: AppColors.primaryDark,
                            fontFeatures: AppTypography.tabular,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),

            // Clean inline banner card between Cleaning Log and Recovery Tips
            const BannerAdSlot.inlineCard(
              key: ValueKey('inline_history_banner'),
              horizontalPadding: 20,
              verticalMargin: 14,
            ),

            const SizedBox(height: 10),
            Text(l10n.t('tips_title'), style: AppTypography.titleLarge),
            const SizedBox(height: 10),
            ..._tips.map((tip) {
              final checked = storage.isWaterTipChecked(tip.id);
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: SectionCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  onTap: () async {
                    await storage.setWaterTipChecked(tip.id, !checked);
                    setState(() {});
                  },
                  child: Row(
                    children: [
                      Checkbox(
                        value: checked,
                        activeColor:
                            tip.isDo ? AppColors.success : AppColors.danger,
                        onChanged: (val) async {
                          await storage.setWaterTipChecked(
                            tip.id,
                            val ?? false,
                          );
                          setState(() {});
                        },
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  tip.isDo
                                      ? Icons.check_rounded
                                      : Icons.close_rounded,
                                  size: 16,
                                  color: tip.isDo
                                      ? AppColors.success
                                      : AppColors.danger,
                                ),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    tip.title,
                                    style: AppTypography.bodyMedium.copyWith(
                                      color: AppColors.inkPrimary,
                                      fontWeight: FontWeight.w600,
                                      decoration: checked
                                          ? TextDecoration.lineThrough
                                          : null,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              tip.detail,
                              style: AppTypography.bodySmall,
                            ),
                          ],
                        ),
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
