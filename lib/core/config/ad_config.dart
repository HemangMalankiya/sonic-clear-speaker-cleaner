/// Centralized AdMob configuration.
///
/// All IDs below are **official Google Mobile Ads Test Ad Unit IDs**.
/// Replace them with your production AdMob IDs from the AdMob Console
/// before publishing to Google Play.
class AdConfig {
  const AdConfig._();

  // Official Google Android Test Ad Unit IDs
  static const String androidBannerId =
      'ca-app-pub-3940256099942544/9214589741'; // Anchored Adaptive Banner
  static const String androidInterstitialId =
      'ca-app-pub-3940256099942544/1033173712';
  static const String androidRewardedId =
      'ca-app-pub-3940256099942544/5224354917';
  static const String androidAppOpenId =
      'ca-app-pub-3940256099942544/9257395921';

  // Production-friendly, user-respectful frequency caps
  /// Show at most 1 interstitial every N completed cleaning sessions.
  static const int interstitialEveryNSessions = 2;

  /// Minimum cooldown between interstitial ads in seconds.
  static const int interstitialCooldownSeconds = 180;

  /// Minimum cooldown between App Open ads in seconds.
  static const int appOpenCooldownSeconds = 240;

  /// Duration for which a Rewarded-unlocked preset stays available (minutes).
  static const int rewardedUnlockMinutes = 30;

  // Placeholder app links (replace with real Play Store / privacy policy URLs)
  static const String packageName = 'com.lmdevops.sonicclear';
  static const String playStoreUrl =
      'https://play.google.com/store/apps/details?id=com.lmdevops.sonicclear';
  static const String privacyPolicyUrl =
      'https://lmdevops.example.com/sonicclear/privacy-policy';
}
