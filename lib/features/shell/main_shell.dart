import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/services/app_providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/banner_ad_slot.dart';
import '../cleaner/cleaner_screen.dart';
import '../history/history_screen.dart';
import '../settings/settings_screen.dart';
import '../tools/tools_screen.dart';

class MainShell extends ConsumerStatefulWidget {
  const MainShell({super.key});

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell> {
  int _selectedIndex = 0;

  static const List<Widget> _pages = [
    CleanerScreen(),
    ToolsScreen(),
    HistoryScreen(),
    SettingsScreen(),
  ];

  @override
  void dispose() {
    ref.read(audioServiceProvider).stopAudio();
    ref.read(audioServiceProvider).stopDecibelMeter();
    super.dispose();
  }

  void _onDestinationSelected(int index) {
    if (index == _selectedIndex) return;
    // Stop active tones cleanly when switching away from audio tabs
    ref.read(audioServiceProvider).stopAudio();
    setState(() => _selectedIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return PopScope(
      canPop: _selectedIndex == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _selectedIndex != 0) {
          _onDestinationSelected(0);
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: IndexedStack(
          index: _selectedIndex,
          children: _pages,
        ),
        bottomNavigationBar: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const BannerAdSlot(),
            Container(
              decoration: const BoxDecoration(
                color: AppColors.surface,
                border: Border(
                  top: BorderSide(color: AppColors.border, width: 1),
                ),
              ),
              child: SafeArea(
                top: false,
                child: NavigationBar(
                  selectedIndex: _selectedIndex,
                  onDestinationSelected: _onDestinationSelected,
                  destinations: [
                    NavigationDestination(
                      icon: const Icon(Icons.water_drop_outlined),
                      selectedIcon: const Icon(Icons.water_drop_rounded),
                      label: l10n.t('nav_clean'),
                    ),
                    NavigationDestination(
                      icon: const Icon(Icons.tune_rounded),
                      selectedIcon: const Icon(Icons.tune_rounded),
                      label: l10n.t('nav_tools'),
                    ),
                    NavigationDestination(
                      icon: const Icon(Icons.history_rounded),
                      selectedIcon: const Icon(Icons.history_rounded),
                      label: l10n.t('nav_history'),
                    ),
                    NavigationDestination(
                      icon: const Icon(Icons.settings_outlined),
                      selectedIcon: const Icon(Icons.settings_rounded),
                      label: l10n.t('nav_settings'),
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
