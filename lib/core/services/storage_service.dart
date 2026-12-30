import 'package:shared_preferences/shared_preferences.dart';

import '../config/ad_config.dart';
import '../models/cleaning_record.dart';

class StorageService {
  StorageService(this._prefs);

  final SharedPreferences _prefs;

  static const String _keyFirstTime = 'isFirstTimeUser';
  static const String _keyLanguage = 'selectedLanguage';
  static const String _keyHaptic = 'hapticEnabled';
  static const String _keySafetyWarning = 'safetyWarningEnabled';
  static const String _keyReminder = 'weeklyReminderEnabled';
  static const String _keyHistory = 'cleaningHistoryJson';
  static const String _keyCompletedSessions = 'completedCleanSessions';
  static const String _keyCompletedToolActions = 'completedToolActions';
  static const String _keyLastInterstitialMs = 'lastInterstitialShownMs';
  static const String _keyLastAppOpenMs = 'lastAppOpenShownMs';
  static const String _keyUnlockPrefix = 'rewardedUnlock_';
  static const String _keyChecklistPrefix = 'waterTipChecked_';

  bool get isFirstTimeUser => _prefs.getBool(_keyFirstTime) ?? true;
  Future<void> setFirstTimeCompleted() => _prefs.setBool(_keyFirstTime, false);

  String get selectedLanguage => _prefs.getString(_keyLanguage) ?? 'en';
  Future<void> setSelectedLanguage(String code) =>
      _prefs.setString(_keyLanguage, code);

  bool get hapticEnabled => _prefs.getBool(_keyHaptic) ?? true;
  Future<void> setHapticEnabled(bool value) =>
      _prefs.setBool(_keyHaptic, value);

  bool get safetyWarningEnabled => _prefs.getBool(_keySafetyWarning) ?? true;
  Future<void> setSafetyWarningEnabled(bool value) =>
      _prefs.setBool(_keySafetyWarning, value);

  bool get weeklyReminderEnabled => _prefs.getBool(_keyReminder) ?? false;
  Future<void> setWeeklyReminderEnabled(bool value) =>
      _prefs.setBool(_keyReminder, value);

  List<CleaningRecord> loadHistory() =>
      CleaningRecord.decodeList(_prefs.getString(_keyHistory));

  Future<void> saveHistory(List<CleaningRecord> records) =>
      _prefs.setString(_keyHistory, CleaningRecord.encodeList(records));

  int get completedSessions => _prefs.getInt(_keyCompletedSessions) ?? 0;
  Future<int> incrementCompletedSessions() async {
    final next = completedSessions + 1;
    await _prefs.setInt(_keyCompletedSessions, next);
    return next;
  }

  int get completedToolActions => _prefs.getInt(_keyCompletedToolActions) ?? 0;
  Future<int> incrementCompletedToolActions() async {
    final next = completedToolActions + 1;
    await _prefs.setInt(_keyCompletedToolActions, next);
    return next;
  }

  int get lastInterstitialShownMs => _prefs.getInt(_keyLastInterstitialMs) ?? 0;
  Future<void> markInterstitialShown() => _prefs.setInt(
        _keyLastInterstitialMs,
        DateTime.now().millisecondsSinceEpoch,
      );

  int get lastAppOpenShownMs => _prefs.getInt(_keyLastAppOpenMs) ?? 0;
  Future<void> markAppOpenShown() => _prefs.setInt(
        _keyLastAppOpenMs,
        DateTime.now().millisecondsSinceEpoch,
      );

  Future<void> unlockRewardedFeature(String featureId) {
    final expiresAt = DateTime.now()
        .add(const Duration(minutes: AdConfig.rewardedUnlockMinutes))
        .millisecondsSinceEpoch;
    return _prefs.setInt('$_keyUnlockPrefix$featureId', expiresAt);
  }

  bool isRewardedFeatureUnlocked(String featureId) {
    final expiresAt = _prefs.getInt('$_keyUnlockPrefix$featureId') ?? 0;
    return expiresAt > DateTime.now().millisecondsSinceEpoch;
  }

  bool isWaterTipChecked(String tipId) =>
      _prefs.getBool('$_keyChecklistPrefix$tipId') ?? false;

  Future<void> setWaterTipChecked(String tipId, bool checked) =>
      _prefs.setBool('$_keyChecklistPrefix$tipId', checked);
}
