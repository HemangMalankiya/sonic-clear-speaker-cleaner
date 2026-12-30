import 'package:flutter/foundation.dart';

/// Centralized AdMob configuration (100% ads-only, NO IAP).
///
/// Automatically switches between **official Google Test Ad Unit IDs**
/// in debug/profile builds (`!kReleaseMode`) and **real production Ad Unit IDs**
/// in release builds (`kReleaseMode`).
class AdConfig {
  const AdConfig._();

  // --- Production Ad Unit IDs (used automatically in release builds) ---
  static const String _prodBottomBannerId =
      'ca-app-pub-2840730950289723/5546475024'; // SonicClear_Bottom_Banner
  static const String _prodInlineBannerId =
      'ca-app-pub-2840730950289723/7068062375'; // SonicClear_Inline_Banner
  static const String _prodInterstitialId =
      'ca-app-pub-2840730950289723/4138646700'; // SonicClear_Interstitial
  static const String _prodRewardedId =
      'ca-app-pub-2840730950289723/2362530607'; // SonicClear_Rewarded
  static const String _prodAppOpenId =
      'ca-app-pub-2840730950289723/6740759316'; // SonicClear_AppOpen

  // --- Official Google Android Test Ad Unit IDs (debug / profile builds) ---
  static const String _testAdaptiveBannerId =
      'ca-app-pub-3940256099942544/9214589741';
  static const String _testStandardBannerId =
      'ca-app-pub-3940256099942544/6300978111';
  static const String _testNativeId =
      'ca-app-pub-3940256099942544/2247696110';
  static const String _testInterstitialId =
      'ca-app-pub-3940256099942544/1033173712';
  static const String _testRewardedId =
      'ca-app-pub-3940256099942544/5224354917';
  static const String _testAppOpenId =
      'ca-app-pub-3940256099942544/9257395921';

  // --- Active IDs resolved cleanly via kReleaseMode ---
  static String get bottomBannerId =>
      kReleaseMode ? _prodBottomBannerId : _testAdaptiveBannerId;

  static String get bottomBannerFallbackId =>
      kReleaseMode ? _prodBottomBannerId : _testStandardBannerId;

  static String get inlineBannerId =>
      kReleaseMode ? _prodInlineBannerId : _testAdaptiveBannerId;

  static String get inlineBannerFallbackId =>
      kReleaseMode ? _prodInlineBannerId : _testStandardBannerId;

  static String get androidNativeId => _testNativeId;

  static String get androidInterstitialId =>
      kReleaseMode ? _prodInterstitialId : _testInterstitialId;

  static String get androidRewardedId =>
      kReleaseMode ? _prodRewardedId : _testRewardedId;

  static String get androidAppOpenId =>
      kReleaseMode ? _prodAppOpenId : _testAppOpenId;

  // Balanced "Medium" AdMob frequency caps (strong revenue + respectful UX)
  /// Show interstitial after completed cleaning session respecting cooldown.
  static const int interstitialEveryNCleans = 1;

  /// Show interstitial after every Nth completed tool test/preset action.
  static const int interstitialEveryNToolActions = 2;

  /// Cooldown between interstitial ads (seconds) — strictly 90–120s window.
  static const int interstitialCooldownSeconds = 105;

  /// Respectful App Open ad cooldown on warm resume / cold start (3 hours).
  static const int appOpenCooldownSeconds = 10800;

  /// Duration for which a Rewarded-unlocked preset stays available (minutes).
  static const int rewardedUnlockMinutes = 30;

  // App metadata & links
  static const String packageName = 'com.lmdevops.sonicclear';
  static const String supportEmail = 'hsmalankiya26@gmail.com';
  static const String playStoreUrl =
      'https://play.google.com/store/apps/details?id=com.lmdevops.sonicclear';
  static const String privacyPolicyUrl =
      'https://sites.google.com/view/sonicclear-speaker-water-eject/home';
}
