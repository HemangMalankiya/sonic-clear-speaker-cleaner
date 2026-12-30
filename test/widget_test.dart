import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sonic_clear/app.dart';
import 'package:sonic_clear/core/config/ad_config.dart';
import 'package:sonic_clear/core/localization/app_localizations.dart';
import 'package:sonic_clear/core/models/app_language.dart';
import 'package:sonic_clear/core/models/cleaning_record.dart';
import 'package:sonic_clear/core/services/ad_service.dart';
import 'package:sonic_clear/core/services/app_providers.dart';
import 'package:sonic_clear/core/services/storage_service.dart';
import 'package:sonic_clear/features/settings/settings_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Localization covers all 9 requested languages', () {
    expect(AppLanguage.supported.length, 9);
    for (final lang in AppLanguage.supported) {
      final l10n = AppLocalizations(Locale(lang.code));
      expect(l10n.t('app_name'), isNotEmpty);
      expect(l10n.t('start_clean'), isNotEmpty);
      expect(l10n.t('nav_clean'), isNotEmpty);
    }
    expect(AppLanguage.byCode('ar').isRtl, isTrue);
  });

  test('CleaningRecord encodes and decodes history cleanly', () {
    final original = [
      const CleaningRecord(
        id: '1',
        modeId: 'water_eject',
        modeTitle: 'Water Eject',
        speakerTarget: 'Main Speaker',
        durationSeconds: 30,
        completedAtIso: '2026-12-30T05:00:00.000Z',
      ),
    ];
    final json = CleaningRecord.encodeList(original);
    final decoded = CleaningRecord.decodeList(json);
    expect(decoded.length, 1);
    expect(decoded.first.modeId, 'water_eject');
    expect(decoded.first.durationSeconds, 30);
  });

  test('StorageService manages first-time flag, counters, and rewarded unlocks',
      () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final storage = StorageService(prefs);

    expect(storage.isFirstTimeUser, isTrue);
    expect(storage.selectedLanguage, 'en');

    await storage.setSelectedLanguage('hi');
    await storage.setFirstTimeCompleted();
    await storage.unlockRewardedFeature('ultra_clean');
    final actions = await storage.incrementCompletedToolActions();

    expect(storage.isFirstTimeUser, isFalse);
    expect(storage.selectedLanguage, 'hi');
    expect(storage.isRewardedFeatureUnlocked('ultra_clean'), isTrue);
    expect(actions, 1);
  });

  testWidgets('Splash -> Onboarding renders cleanly on compact 360x640 screen',
      (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({'isFirstTimeUser': true});
    final prefs = await SharedPreferences.getInstance();
    final storage = StorageService(prefs);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          storageServiceProvider.overrideWithValue(storage),
          adServiceProvider.overrideWithValue(_NoopAdService(storage)),
        ],
        child: const SonicClearApp(),
      ),
    );
    await tester.pump();

    expect(find.text('SonicClear'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 1700));
    await tester.pump(const Duration(milliseconds: 450));
    expect(find.text('Instant Water Eject'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'MainShell floating nav bar & 4 tabs render without overflow at 360x640 (German) and exclude IAP',
      (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({
      'isFirstTimeUser': false,
      'selectedLanguage': 'de',
    });
    final prefs = await SharedPreferences.getInstance();
    final storage = StorageService(prefs);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          storageServiceProvider.overrideWithValue(storage),
          adServiceProvider.overrideWithValue(_NoopAdService(storage)),
        ],
        child: const SonicClearApp(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1700));
    await tester.pump(const Duration(milliseconds: 500));

    // Tab 0: Clean (Home Top Bar displays SonicClear + active pill shows Reinigen)
    expect(find.text('SonicClear'), findsOneWidget);
    expect(find.text('Reinigen'), findsOneWidget);
    expect(find.byKey(const ValueKey('bottom_dock_banner')), findsOneWidget);
    expect(
      find.byKey(const ValueKey('inline_clean_banner'), skipOffstage: false),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);

    // Tab 1: Tools (inline banner sits below StereoTestCard inside lazy ListView)
    await tester.tap(find.byIcon(Icons.tune_rounded).last);
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('Manuell & Tools'), findsOneWidget);
    await tester.drag(find.byType(ListView).first, const Offset(0, -450));
    await tester.pump(const Duration(milliseconds: 250));
    expect(
      find.byKey(const ValueKey('inline_tools_banner'), skipOffstage: false),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);

    // Tab 2: History
    await tester.tap(find.byIcon(Icons.history_rounded).last);
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('Verlauf & Tipps'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('inline_history_banner'), skipOffstage: false),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);

    // Tab 3: Settings (confirm 100% ads-only — no Remove Ads / IAP row)
    await tester.tap(find.byIcon(Icons.settings_outlined).last);
    await tester.pump(const Duration(milliseconds: 350));
    expect(
      find.byKey(const ValueKey('inline_settings_banner'), skipOffstage: false),
      findsOneWidget,
    );
    expect(find.text('Werbung entfernen'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Zero overflow on tall 20:9 phone (412x915) and tablet (800x1280)',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'isFirstTimeUser': false,
      'selectedLanguage': 'en',
    });
    final prefs = await SharedPreferences.getInstance();
    final storage = StorageService(prefs);

    for (final screenSize in const [Size(412, 915), Size(800, 1280)]) {
      tester.view.physicalSize = screenSize;
      tester.view.devicePixelRatio = 1.0;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            storageServiceProvider.overrideWithValue(storage),
            adServiceProvider.overrideWithValue(_NoopAdService(storage)),
          ],
          child: const SonicClearApp(),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1700));
      await tester.pump(const Duration(milliseconds: 450));
      expect(find.byKey(const ValueKey('bottom_dock_banner')), findsOneWidget);
      expect(tester.takeException(), isNull);
    }

    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  });

  testWidgets('Settings Privacy Policy tile launches live Google Sites URL',
      (tester) async {
    expect(
      AdConfig.privacyPolicyUrl,
      'https://sites.google.com/view/sonicclear-speaker-water-eject/home',
    );
    expect(AdConfig.supportEmail, 'hsmalankiya26@gmail.com');

    final launchedUrls = <String>[];
    const channel = MethodChannel('plugins.flutter.io/url_launcher');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'launch' || call.method == 'launchUrl') {
        final args = call.arguments as Map<dynamic, dynamic>;
        launchedUrls.add(args['url'] as String);
        return true;
      }
      if (call.method == 'canLaunch') return true;
      return null;
    });
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });

    SharedPreferences.setMockInitialValues({
      'isFirstTimeUser': false,
      'selectedLanguage': 'en',
    });
    final prefs = await SharedPreferences.getInstance();
    final storage = StorageService(prefs);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          storageServiceProvider.overrideWithValue(storage),
          adServiceProvider.overrideWithValue(_NoopAdService(storage)),
        ],
        child: MaterialApp(
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: const SettingsScreen(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));

    final privacyFinder = find.text('Privacy Policy');
    await tester.ensureVisible(privacyFinder);
    await tester.tap(privacyFinder);
    await tester.pumpAndSettle();

    expect(
      launchedUrls,
      contains(
        'https://sites.google.com/view/sonicclear-speaker-water-eject/home',
      ),
    );
    expect(find.textContaining('Could not open link'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}

class _NoopAdService extends AdService {
  _NoopAdService(super.storage);

  @override
  Future<void> initialize() async {
    rewardedStatus.value = RewardedAdStatus.ready;
  }

  @override
  Future<void> maybeShowAppOpen() async {}
}
