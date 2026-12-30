import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sonic_clear/app.dart';
import 'package:sonic_clear/core/localization/app_localizations.dart';
import 'package:sonic_clear/core/models/app_language.dart';
import 'package:sonic_clear/core/models/cleaning_record.dart';
import 'package:sonic_clear/core/services/ad_service.dart';
import 'package:sonic_clear/core/services/app_providers.dart';
import 'package:sonic_clear/core/services/storage_service.dart';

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

  test('StorageService manages first-time flag, language, and rewarded unlocks',
      () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final storage = StorageService(prefs);

    expect(storage.isFirstTimeUser, isTrue);
    expect(storage.selectedLanguage, 'en');

    await storage.setSelectedLanguage('hi');
    await storage.setFirstTimeCompleted();
    await storage.unlockRewardedFeature('ultra_clean');

    expect(storage.isFirstTimeUser, isFalse);
    expect(storage.selectedLanguage, 'hi');
    expect(storage.isRewardedFeatureUnlocked('ultra_clean'), isTrue);
  });

  testWidgets('SonicClearApp renders splash screen and transitions cleanly',
      (tester) async {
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
    await tester.pump(const Duration(milliseconds: 1600));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Instant Water Eject'), findsOneWidget);
  });
}

class _NoopAdService extends AdService {
  _NoopAdService(super.storage);

  @override
  Future<void> initialize() async {}

  @override
  Future<void> maybeShowAppOpen() async {}
}
