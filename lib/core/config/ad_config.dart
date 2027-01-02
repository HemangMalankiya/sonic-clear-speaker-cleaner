/// Centralized AdMob configuration (100% ads-only, NO IAP).
///
/// Closed Testing build: uses **ONLY official Google Android Test Ad Unit IDs**
/// (`ca-app-pub-3940256099942544/...`) across all build modes so no live ads
/// are ever requested or served during testing.
class AdConfig {
  const AdConfig._();

  // --- Official Google Android Test Ad Unit IDs (Closed Testing) ---
  static const String _testBannerId =
      'ca-app-pub-3940256099942544/6300978111';
  static const String _testInterstitialId =
      'ca-app-pub-3940256099942544/1033173712';
  static const String _testRewardedId =
      'ca-app-pub-3940256099942544/5224354917';
  static const String _testRewardedInterstitialId =
      'ca-app-pub-3940256099942544/5354046379';
  static const String _testNativeId =
      'ca-app-pub-3940256099942544/2247696110';
  static const String _testAppOpenId =
      'ca-app-pub-3940256099942544/9257395921';

  // --- Active IDs (strictly Google Test IDs only) ---
  static String get bottomBannerId => _testBannerId;

  static String get bottomBannerFallbackId => _testBannerId;

  static String get inlineBannerId => _testBannerId;

  static String get inlineBannerFallbackId => _testBannerId;

  static String get androidNativeId => _testNativeId;

  static String get androidInterstitialId => _testInterstitialId;

  static String get androidRewardedId => _testRewardedId;

  static String get androidRewardedInterstitialId =>
      _testRewardedInterstitialId;

  static String get androidAppOpenId => _testAppOpenId;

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
