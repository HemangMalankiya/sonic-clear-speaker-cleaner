import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/config/ad_config.dart';
import '../../core/localization/app_localizations.dart';
import '../../core/models/app_language.dart';
import '../../core/services/app_providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/banner_ad_slot.dart';
import '../../core/widgets/gradient_button.dart';
import '../../core/widgets/section_card.dart';
import '../../core/widgets/staggered_entrance.dart';
import '../language/language_screen.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _openUrl(BuildContext context, String url) async {
    final uri = Uri.parse(url);
    try {
      var launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched) {
        launched = await launchUrl(uri, mode: LaunchMode.platformDefault);
      }
      if (!launched && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not open link: $url')),
        );
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not open link: $url')),
        );
      }
    }
  }

  Future<void> _shareApp() async {
    await Share.share(
      'Eject water and clear dust from your phone speaker with SonicClear: ${AdConfig.playStoreUrl}',
      subject: 'SonicClear: Speaker & Water Eject',
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final prefs = ref.watch(appPreferencesProvider);
    final locale = ref.watch(localeProvider);
    final currentLang = AppLanguage.byCode(locale.languageCode);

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
                l10n.t('settings_title'),
                style: AppTypography.headlineMedium,
              ),
            ),
            const SizedBox(height: 18),

            // Preferences section
            StaggeredEntrance(
              index: 1,
              child: SectionCard(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(
                  children: [
                    _SettingsTile(
                      icon: Icons.translate_rounded,
                      title: l10n.t('setting_language'),
                      subtitle:
                          '${currentLang.nativeName} (${currentLang.name})',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              const LanguageScreen(isFirstTimeFlow: false),
                        ),
                      ),
                    ),
                    const Divider(height: 1, indent: 68),
                    _SwitchSettingsTile(
                      icon: Icons.vibration_rounded,
                      title: l10n.t('setting_haptic'),
                      subtitle: l10n.t('setting_haptic_sub'),
                      value: prefs.hapticEnabled,
                      onChanged: (val) => ref
                          .read(appPreferencesProvider.notifier)
                          .setHaptic(val),
                    ),
                    const Divider(height: 1, indent: 68),
                    _SwitchSettingsTile(
                      icon: Icons.shield_outlined,
                      title: l10n.t('setting_safety'),
                      subtitle: l10n.t('setting_safety_sub'),
                      value: prefs.safetyWarningEnabled,
                      onChanged: (val) => ref
                          .read(appPreferencesProvider.notifier)
                          .setSafetyWarning(val),
                    ),
                  ],
                ),
              ),
            ),
            const BannerAdSlot.inlineCard(
              key: ValueKey('inline_settings_banner'),
              horizontalPadding: 20,
              verticalMargin: 14,
            ),
            const SizedBox(height: 6),

            // Support & legal section (100% free, ads-supported — no IAP)
            StaggeredEntrance(
              index: 2,
              child: SectionCard(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(
                  children: [
                    _SettingsTile(
                      icon: Icons.star_outline_rounded,
                      title: l10n.t('setting_rate'),
                      subtitle: 'Google Play Store',
                      onTap: () => _openUrl(context, AdConfig.playStoreUrl),
                    ),
                    const Divider(height: 1, indent: 68),
                    _SettingsTile(
                      icon: Icons.share_outlined,
                      title: l10n.t('setting_share'),
                      subtitle: l10n.t('app_tagline'),
                      onTap: _shareApp,
                    ),
                    const Divider(height: 1, indent: 68),
                    _SettingsTile(
                      icon: Icons.privacy_tip_outlined,
                      title: l10n.t('setting_privacy'),
                      subtitle: 'Data safety & ad consent info',
                      onTap: () => _openUrl(context, AdConfig.privacyPolicyUrl),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // About footer card with uploaded app icon
            StaggeredEntrance(
              index: 3,
              child: SectionCard(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: AppRadius.smAll,
                      child: Image.asset(
                        'assets/icon/app_icon.png',
                        width: 46,
                        height: 46,
                        fit: BoxFit.cover,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'SonicClear: Speaker & Water Eject',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.titleMedium
                                .copyWith(fontSize: 15),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'v1.0.2 (4)   ${AdConfig.packageName}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  const _SettingsTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      leading: GradientIconBadge(icon: icon, size: 38, iconSize: 19),
      title: Text(
        title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppTypography.titleMedium.copyWith(fontSize: 15),
      ),
      subtitle: Text(
        subtitle,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: AppTypography.bodySmall,
      ),
      trailing: const Icon(
        Icons.chevron_right_rounded,
        color: AppColors.inkTertiary,
      ),
    );
  }
}

class _SwitchSettingsTile extends StatelessWidget {
  const _SwitchSettingsTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      leading: GradientIconBadge(icon: icon, size: 38, iconSize: 19),
      title: Text(
        title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppTypography.titleMedium.copyWith(fontSize: 15),
      ),
      subtitle: Text(
        subtitle,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: AppTypography.bodySmall,
      ),
      trailing: Switch(value: value, onChanged: onChanged),
    );
  }
}
