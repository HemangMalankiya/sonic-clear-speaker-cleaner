import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/app_language.dart';
import '../models/cleaning_record.dart';
import 'ad_service.dart';
import 'audio_service.dart';
import 'storage_service.dart';

final storageServiceProvider = Provider<StorageService>((ref) {
  throw UnimplementedError('StorageService must be overridden in main()');
});

final audioServiceProvider = Provider<AudioService>((ref) {
  return AudioService();
});

final adServiceProvider = Provider<AdService>((ref) {
  final storage = ref.watch(storageServiceProvider);
  final service = AdService(storage);
  ref.onDispose(service.dispose);
  return service;
});

/// Selected app locale persisted in SharedPreferences.
class LocaleNotifier extends StateNotifier<Locale> {
  LocaleNotifier(this._storage)
      : super(AppLanguage.byCode(_storage.selectedLanguage).locale);

  final StorageService _storage;

  Future<void> setLanguage(String code) async {
    await _storage.setSelectedLanguage(code);
    state = AppLanguage.byCode(code).locale;
  }
}

final localeProvider = StateNotifierProvider<LocaleNotifier, Locale>((ref) {
  return LocaleNotifier(ref.watch(storageServiceProvider));
});

/// User preferences state (haptic sync, safety prompt, weekly reminder).
class AppPreferencesState {
  const AppPreferencesState({
    required this.hapticEnabled,
    required this.safetyWarningEnabled,
    required this.weeklyReminderEnabled,
  });

  final bool hapticEnabled;
  final bool safetyWarningEnabled;
  final bool weeklyReminderEnabled;

  AppPreferencesState copyWith({
    bool? hapticEnabled,
    bool? safetyWarningEnabled,
    bool? weeklyReminderEnabled,
  }) {
    return AppPreferencesState(
      hapticEnabled: hapticEnabled ?? this.hapticEnabled,
      safetyWarningEnabled: safetyWarningEnabled ?? this.safetyWarningEnabled,
      weeklyReminderEnabled:
          weeklyReminderEnabled ?? this.weeklyReminderEnabled,
    );
  }
}

class AppPreferencesNotifier extends StateNotifier<AppPreferencesState> {
  AppPreferencesNotifier(this._storage)
      : super(
          AppPreferencesState(
            hapticEnabled: _storage.hapticEnabled,
            safetyWarningEnabled: _storage.safetyWarningEnabled,
            weeklyReminderEnabled: _storage.weeklyReminderEnabled,
          ),
        );

  final StorageService _storage;

  Future<void> setHaptic(bool value) async {
    await _storage.setHapticEnabled(value);
    state = state.copyWith(hapticEnabled: value);
  }

  Future<void> setSafetyWarning(bool value) async {
    await _storage.setSafetyWarningEnabled(value);
    state = state.copyWith(safetyWarningEnabled: value);
  }

  Future<void> setWeeklyReminder(bool value) async {
    await _storage.setWeeklyReminderEnabled(value);
    state = state.copyWith(weeklyReminderEnabled: value);
  }
}

final appPreferencesProvider =
    StateNotifierProvider<AppPreferencesNotifier, AppPreferencesState>((ref) {
  return AppPreferencesNotifier(ref.watch(storageServiceProvider));
});

/// Persistent cleaning history log.
class HistoryNotifier extends StateNotifier<List<CleaningRecord>> {
  HistoryNotifier(this._storage) : super(_storage.loadHistory());

  final StorageService _storage;

  Future<void> addRecord(CleaningRecord record) async {
    final updated = [record, ...state].take(100).toList();
    state = updated;
    await _storage.saveHistory(updated);
  }

  Future<void> clearAll() async {
    state = [];
    await _storage.saveHistory([]);
  }
}

final historyProvider =
    StateNotifierProvider<HistoryNotifier, List<CleaningRecord>>((ref) {
  return HistoryNotifier(ref.watch(storageServiceProvider));
});

/// Live audio telemetry broadcast from native Kotlin AudioTrack engine.
final audioTelemetryProvider = StreamProvider<AudioTelemetry>((ref) {
  return ref.watch(audioServiceProvider).audioStream;
});

/// Tracks temporary rewarded unlock refresh ticks.
final rewardedUnlockTickProvider = StateProvider<int>((ref) => 0);
