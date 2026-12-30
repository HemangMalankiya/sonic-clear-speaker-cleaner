import 'package:material_ui/material_ui.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/localization/app_localizations.dart';
import 'core/services/app_providers.dart';
import 'core/theme/app_theme.dart';
import 'features/splash/splash_screen.dart';

class SonicClearApp extends ConsumerWidget {
  const SonicClearApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(localeProvider);

    return MaterialApp(
      title: 'SonicClear: Speaker & Water Eject',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme(),
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        
      ],
      home: const SplashScreen(),
    );
  }
}
