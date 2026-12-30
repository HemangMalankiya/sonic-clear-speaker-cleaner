/// Centralized AdMob configuration (100% ads-only, NO IAP).
///
/// All IDs below are **official Google Mobile Ads Test Ad Unit IDs**.
/// Replace them with your production AdMob IDs from the AdMob Console
/// before publishing to Google Play.
class AdConfig {
  const AdConfig._();

  // Official Google Android Test Ad Unit IDs
  static const String androidBannerId =
      'ca-app-pub-3940256099942544/9214589741'; // Adaptive Banner (inline/compact)
  static const String androidStandardBannerId =
      'ca-app-pub-3940256099942544/6300978111'; // Standard 320x50 Banner fallback
  static const String androidNativeId =
      'ca-app-pub-3940256099942544/2247696110'; // Native Advanced (Medium Card)
  static const String androidInterstitialId =
      'ca-app-pub-3940256099942544/1033173712';
  static const String androidRewardedId =
      'ca-app-pub-3940256099942544/5224354917';
  static const String androidAppOpenId =
      'ca-app-pub-3940256099942544/9257395921';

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

  // App metadata & links (replace privacyPolicyUrl before Play Store upload)
  static const String packageName = 'com.lmdevops.sonicclear';
  static const String playStoreUrl =
      'https://play.google.com/store/apps/details?id=com.lmdevops.sonicclear';
  static const String privacyPolicyUrl =
      'https://lmdevops.example.com/sonicclear/privacy-policy';
}
