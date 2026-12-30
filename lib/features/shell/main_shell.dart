import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/services/app_providers.dart';
import '../../core/services/audio_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/banner_ad_slot.dart';
import '../../core/widgets/floating_nav_bar.dart';
import '../cleaner/cleaner_screen.dart';
import '../history/history_screen.dart';
import '../settings/settings_screen.dart';
import '../tools/tools_screen.dart';

class MainShell extends ConsumerStatefulWidget {
  const MainShell({super.key});

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell>
    with WidgetsBindingObserver {
  int _selectedIndex = 0;
  late final AudioService _audioService;

  static const List<Widget> _pages = [
    CleanerScreen(),
    ToolsScreen(),
    HistoryScreen(),
    SettingsScreen(),
  ];

  @override
  void initState() {
    super.initState();
    _audioService = ref.read(audioServiceProvider);
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(ref.read(adServiceProvider).maybeShowAppOpen());
    } else if (state == AppLifecycleState.detached) {
      _audioService.stopAudio();
      _audioService.stopDecibelMeter();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _audioService.stopAudio();
    _audioService.stopDecibelMeter();
    super.dispose();
  }

  void _onDestinationSelected(int index) {
    if (index == _selectedIndex) return;
    _audioService.stopAudio();
    setState(() => _selectedIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        systemNavigationBarColor: AppColors.background,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: PopScope(
        canPop: _selectedIndex == 0,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop && _selectedIndex != 0) {
            _onDestinationSelected(0);
          }
        },
        child: Scaffold(
          backgroundColor: AppColors.background,
          body: Stack(
            children: [
              IndexedStack(
                index: _selectedIndex,
                children: _pages,
              ),
              // STRICT RULE: Compact banner ad sits cleanly ABOVE the floating bottom bar
              // (10dp vertical gap handled inside BannerAdSlot.bottomDock when loaded).
              // NEVER place any banner ad below the floating bottom navigation bar.
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: SafeArea(
                  top: false,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const BannerAdSlot.bottomDock(
                        key: ValueKey('bottom_dock_banner'),
                      ),
                      FloatingNavBar(
                        selectedIndex: _selectedIndex,
                        onSelected: _onDestinationSelected,
                        items: [
                          FloatingNavItem(
                            icon: Icons.water_drop_outlined,
                            activeIcon: Icons.water_drop_rounded,
                            label: l10n.t('nav_clean'),
                          ),
                          FloatingNavItem(
                            icon: Icons.tune_rounded,
                            activeIcon: Icons.tune_rounded,
                            label: l10n.t('nav_tools'),
                          ),
                          FloatingNavItem(
                            icon: Icons.history_rounded,
                            activeIcon: Icons.history_rounded,
                            label: l10n.t('nav_history'),
                          ),
                          FloatingNavItem(
                            icon: Icons.settings_outlined,
                            activeIcon: Icons.settings_rounded,
                            label: l10n.t('nav_settings'),
                          ),
                        ],
                      ),
                    ],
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
