import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/models/app_language.dart';
import '../../core/services/app_providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../shell/main_shell.dart';

class LanguageScreen extends ConsumerStatefulWidget {
  const LanguageScreen({super.key, this.isFirstTimeFlow = false});

  final bool isFirstTimeFlow;

  @override
  ConsumerState<LanguageScreen> createState() => _LanguageScreenState();
}

class _LanguageScreenState extends ConsumerState<LanguageScreen> {
  late String _selectedCode;

  @override
  void initState() {
    super.initState();
    _selectedCode = ref.read(storageServiceProvider).selectedLanguage;
  }

  Future<void> _selectLanguage(String code) async {
    setState(() => _selectedCode = code);
    // Live-preview language immediately across title and buttons
    await ref.read(localeProvider.notifier).setLanguage(code);
  }

  Future<void> _confirmAndContinue() async {
    await ref.read(localeProvider.notifier).setLanguage(_selectedCode);
    if (widget.isFirstTimeFlow) {
      await ref.read(storageServiceProvider).setFirstTimeCompleted();
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        PageRouteBuilder<void>(
          pageBuilder: (_, _, _) => const MainShell(),
          transitionsBuilder: (_, animation, _, child) =>
              FadeTransition(opacity: animation, child: child),
          transitionDuration: const Duration(milliseconds: 280),
        ),
      );
    } else {
      if (!mounted) return;
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: widget.isFirstTimeFlow
          ? null
          : AppBar(
              title: Text(l10n.t('setting_language')),
            ),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                widget.isFirstTimeFlow ? 28 : 8,
                20,
                16,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (widget.isFirstTimeFlow) ...[
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppColors.surfaceTinted,
                        borderRadius: AppRadius.mdAll,
                      ),
                      child: const Icon(
                        Icons.translate_rounded,
                        color: AppColors.primaryDark,
                        size: 22,
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  Text(
                    l10n.t('lang_title'),
                    style: AppTypography.headlineMedium.copyWith(fontSize: 25),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    l10n.t('lang_subtitle'),
                    style: AppTypography.bodyMedium,
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                itemCount: AppLanguage.supported.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final lang = AppLanguage.supported[index];
                  final isSelected = lang.code == _selectedCode;

                  return Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: AppRadius.mdAll,
                      onTap: () => _selectLanguage(lang.code),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppColors.surfaceTinted.withValues(alpha: 0.65)
                              : AppColors.surface,
                          borderRadius: AppRadius.mdAll,
                          border: Border.all(
                            color: isSelected
                                ? AppColors.primary
                                : AppColors.border,
                            width: isSelected ? 1.5 : 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 42,
                              height: 42,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? AppColors.primary
                                    : AppColors.surfaceMuted,
                                borderRadius: AppRadius.smAll,
                              ),
                              child: Text(
                                lang.code.toUpperCase(),
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: isSelected
                                      ? AppColors.inkInverse
                                      : AppColors.inkSecondary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    lang.nativeName,
                                    style: AppTypography.titleMedium.copyWith(
                                      color: AppColors.inkPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${lang.name} (${lang.regionHint})',
                                    style: AppTypography.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              isSelected
                                  ? Icons.check_circle_rounded
                                  : Icons.radio_button_unchecked_rounded,
                              color: isSelected
                                  ? AppColors.primaryDark
                                  : AppColors.borderStrong,
                              size: 22,
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              child: ElevatedButton(
                onPressed: _confirmAndContinue,
                child: Text(
                  widget.isFirstTimeFlow
                      ? l10n.t('continue_btn')
                      : l10n.t('done'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
