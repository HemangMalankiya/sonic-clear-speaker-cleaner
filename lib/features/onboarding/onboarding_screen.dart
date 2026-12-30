import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../language/language_screen.dart';

class _OnboardingSlide {
  const _OnboardingSlide({
    required this.imagePath,
    required this.titleKey,
    required this.bodyKey,
  });

  final String imagePath;
  final String titleKey;
  final String bodyKey;
}

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentIndex = 0;

  static const List<_OnboardingSlide> _slides = [
    _OnboardingSlide(
      imagePath: 'assets/images/intro_1.png',
      titleKey: 'ob1_title',
      bodyKey: 'ob1_body',
    ),
    _OnboardingSlide(
      imagePath: 'assets/images/intro_2.png',
      titleKey: 'ob2_title',
      bodyKey: 'ob2_body',
    ),
    _OnboardingSlide(
      imagePath: 'assets/images/intro_3.png',
      titleKey: 'ob3_title',
      bodyKey: 'ob3_body',
    ),
  ];

  void _goToLanguageSelection() {
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        pageBuilder: (_, _, _) => const LanguageScreen(isFirstTimeFlow: true),
        transitionsBuilder: (_, animation, _, child) =>
            FadeTransition(opacity: animation, child: child),
        transitionDuration: const Duration(milliseconds: 280),
      ),
    );
  }

  void _handleNext() {
    if (_currentIndex < _slides.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 340),
        curve: Curves.easeOutCubic,
      );
    } else {
      _goToLanguageSelection();
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isLast = _currentIndex == _slides.length - 1;
    final size = MediaQuery.sizeOf(context);
    final isCompactHeight = size.height < 690;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        extendBodyBehindAppBar: true,
        backgroundColor: AppColors.inkPrimary,
        body: Stack(
          fit: StackFit.expand,
          children: [
            // Full-screen swipeable background illustrations
            PageView.builder(
              controller: _pageController,
              itemCount: _slides.length,
              onPageChanged: (index) => setState(() => _currentIndex = index),
              itemBuilder: (context, index) {
                return Image.asset(
                  _slides[index].imagePath,
                  fit: BoxFit.cover,
                  alignment: Alignment.topCenter,
                );
              },
            ),

            // Subtle top vignette for Skip/brand readability
            const IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0x5A0F172A),
                      Color(0x000F172A),
                      Color(0x280F172A),
                      Color(0xD90F172A),
                      Color(0xF50F172A),
                    ],
                    stops: [0.0, 0.22, 0.48, 0.72, 1.0],
                  ),
                ),
              ),
            ),

            // Top bar inside SafeArea
            SafeArea(
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            l10n.t('app_name'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.titleMedium.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 17,
                            ),
                          ),
                        ),
                        const Spacer(),
                        if (!isLast)
                          TextButton(
                            onPressed: _goToLanguageSelection,
                            style: TextButton.styleFrom(
                              foregroundColor: Colors.white,
                              backgroundColor:
                                  Colors.white.withValues(alpha: 0.14),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 8,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: AppRadius.pillAll,
                              ),
                            ),
                            child: Text(l10n.t('skip')),
                          ),
                      ],
                    ),
                    const Spacer(),

                    // Bottom text overlay + controls inside SafeArea
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 420),
                      child: SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            AnimatedSwitcher(
                              duration: const Duration(milliseconds: 240),
                              child: Column(
                                key: ValueKey<int>(_currentIndex),
                                children: [
                                  Text(
                                    l10n.t(_slides[_currentIndex].titleKey),
                                    textAlign: TextAlign.center,
                                    style:
                                        AppTypography.headlineMedium.copyWith(
                                      fontSize: isCompactHeight ? 22 : 27,
                                      height: 1.18,
                                      color: Colors.white,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    l10n.t(_slides[_currentIndex].bodyKey),
                                    textAlign: TextAlign.center,
                                    style: AppTypography.bodyLarge.copyWith(
                                      fontSize: isCompactHeight ? 14 : 15,
                                      color:
                                          Colors.white.withValues(alpha: 0.86),
                                      height: 1.48,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            SizedBox(height: isCompactHeight ? 18 : 26),

                            // Page indicator pills
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children:
                                  List.generate(_slides.length, (index) {
                                final active = index == _currentIndex;
                                return AnimatedContainer(
                                  duration: const Duration(milliseconds: 240),
                                  curve: Curves.easeOutCubic,
                                  margin:
                                      const EdgeInsets.symmetric(horizontal: 4),
                                  width: active ? 28 : 8,
                                  height: 8,
                                  decoration: BoxDecoration(
                                    color: active
                                        ? AppColors.primary
                                        : Colors.white.withValues(alpha: 0.35),
                                    borderRadius: AppRadius.pillAll,
                                  ),
                                );
                              }),
                            ),
                            SizedBox(height: isCompactHeight ? 18 : 24),

                            ElevatedButton(
                              onPressed: _handleNext,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: Colors.white,
                                minimumSize: Size.fromHeight(
                                  isCompactHeight ? 48 : 54,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: AppRadius.mdAll,
                                ),
                              ),
                              child: Text(
                                isLast
                                    ? l10n.t('get_started')
                                    : l10n.t('next'),
                              ),
                            ),
                            SizedBox(height: isCompactHeight ? 8 : 14),
                          ],
                        ),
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
