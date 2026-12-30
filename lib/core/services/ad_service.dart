import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../config/ad_config.dart';
import 'storage_service.dart';

enum RewardedAdStatus { loading, ready, unavailable }

/// Respectful, frequency-capped AdMob manager (100% ads-only, no IAP)
/// with UMP/GDPR consent scaffolding and reactive rewarded ad readiness.
class AdService {
  AdService(this._storage);

  final StorageService _storage;

  bool _initialized = false;
  bool _isShowingFullScreenAd = false;

  InterstitialAd? _interstitialAd;
  RewardedAd? _rewardedAd;
  AppOpenAd? _appOpenAd;

  final ValueNotifier<RewardedAdStatus> rewardedStatus =
      ValueNotifier<RewardedAdStatus>(RewardedAdStatus.loading);

  bool get isInitialized => _initialized;
  bool get isRewardedReady => _rewardedAd != null;

  /// Initializes UMP consent info (GDPR/Play Store compliant) and MobileAds SDK.
  Future<void> initialize() async {
    if (_initialized) return;
    try {
      await _requestConsentIfRequired();
      await MobileAds.instance.initialize();
      _initialized = true;
      preloadInterstitial();
      preloadRewarded();
      preloadAppOpen();
    } catch (e) {
      debugPrint('AdService initialization skipped/failed: $e');
      rewardedStatus.value = RewardedAdStatus.unavailable;
    }
  }

  /// UMP consent scaffolding. Configure GDPR/CPRA form in AdMob Console.
  Future<void> _requestConsentIfRequired() async {
    final completer = Completer<void>();
    try {
      final params = ConsentRequestParameters();
      ConsentInformation.instance.requestConsentInfoUpdate(
        params,
        () {
          ConsentForm.loadAndShowConsentFormIfRequired((formError) {
            if (formError != null) {
              debugPrint('UMP consent form error: ${formError.message}');
            }
            if (!completer.isCompleted) completer.complete();
          });
        },
        (requestError) {
          debugPrint('UMP consent update error: ${requestError.message}');
          if (!completer.isCompleted) completer.complete();
        },
      );
      await completer.future.timeout(
        const Duration(seconds: 4),
        onTimeout: () {},
      );
    } catch (_) {
      if (!completer.isCompleted) completer.complete();
    }
  }

  void preloadInterstitial() {
    if (!_initialized || _interstitialAd != null) return;
    InterstitialAd.load(
      adUnitId: AdConfig.androidInterstitialId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _interstitialAd = ad;
          ad.fullScreenContentCallback = FullScreenContentCallback(
            onAdDismissedFullScreenContent: (ad) {
              _isShowingFullScreenAd = false;
              ad.dispose();
              _interstitialAd = null;
              preloadInterstitial();
            },
            onAdFailedToShowFullScreenContent: (ad, error) {
              _isShowingFullScreenAd = false;
              ad.dispose();
              _interstitialAd = null;
              preloadInterstitial();
            },
          );
        },
        onAdFailedToLoad: (error) {
          debugPrint('Interstitial failed to load: ${error.message}');
          _interstitialAd = null;
        },
      ),
    );
  }

  /// Shows interstitial ONLY after a completed cleaning session and ONLY when
  /// cooldown cap (90–120s) allows it. Never on launch, back press, or mid-clean.
  Future<void> maybeShowInterstitialAfterCleaning() async {
    final sessions = await _storage.incrementCompletedSessions();
    final matchesInterval = sessions % AdConfig.interstitialEveryNCleans == 0;
    if (!matchesInterval) return;
    await _tryShowInterstitial();
  }

  /// Shows interstitial after every 2nd completed tool action if cooldown passed.
  Future<void> maybeShowInterstitialAfterTool() async {
    final actions = await _storage.incrementCompletedToolActions();
    final matchesInterval =
        actions % AdConfig.interstitialEveryNToolActions == 0;
    if (!matchesInterval) return;
    await _tryShowInterstitial();
  }

  Future<void> _tryShowInterstitial() async {
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final elapsedSec = (nowMs - _storage.lastInterstitialShownMs) / 1000.0;
    final cooldownPassed = elapsedSec >= AdConfig.interstitialCooldownSeconds;

    if (!cooldownPassed || _isShowingFullScreenAd || _interstitialAd == null) {
      if (_interstitialAd == null) preloadInterstitial();
      return;
    }

    _isShowingFullScreenAd = true;
    await _storage.markInterstitialShown();
    await _interstitialAd?.show();
  }

  void preloadRewarded() {
    if (!_initialized || _rewardedAd != null) return;
    rewardedStatus.value = RewardedAdStatus.loading;
    RewardedAd.load(
      adUnitId: AdConfig.androidRewardedId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _rewardedAd = ad;
          rewardedStatus.value = RewardedAdStatus.ready;
        },
        onAdFailedToLoad: (error) {
          debugPrint('Rewarded ad failed to load: ${error.message}');
          _rewardedAd = null;
          rewardedStatus.value = RewardedAdStatus.unavailable;
        },
      ),
    );
  }

  /// Shows optional Rewarded Ad with clear user consent and grants reward callback.
  Future<bool> showRewardedUnlock({
    required String featureId,
    required VoidCallback onUnlocked,
    required VoidCallback onUnavailable,
  }) async {
    if (_storage.isRewardedFeatureUnlocked(featureId)) {
      onUnlocked();
      return true;
    }

    final ad = _rewardedAd;
    if (ad == null || _isShowingFullScreenAd) {
      preloadRewarded();
      onUnavailable();
      return false;
    }

    var rewarded = false;
    final completer = Completer<bool>();
    _isShowingFullScreenAd = true;

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        _isShowingFullScreenAd = false;
        ad.dispose();
        _rewardedAd = null;
        preloadRewarded();
        if (!completer.isCompleted) completer.complete(rewarded);
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        _isShowingFullScreenAd = false;
        ad.dispose();
        _rewardedAd = null;
        preloadRewarded();
        onUnavailable();
        if (!completer.isCompleted) completer.complete(false);
      },
    );

    await ad.show(
      onUserEarnedReward: (_, _) async {
        rewarded = true;
        await _storage.unlockRewardedFeature(featureId);
        onUnlocked();
      },
    );
    return completer.future;
  }

  void preloadAppOpen() {
    if (!_initialized || _appOpenAd != null) return;
    AppOpenAd.load(
      adUnitId: AdConfig.androidAppOpenId,
      request: const AdRequest(),
      adLoadCallback: AppOpenAdLoadCallback(
        onAdLoaded: (ad) {
          _appOpenAd = ad;
        },
        onAdFailedToLoad: (error) {
          debugPrint('AppOpenAd failed to load: ${error.message}');
          _appOpenAd = null;
        },
      ),
    );
  }

  /// Respectful App Open ad: never shown to first-time users during onboarding,
  /// and strictly rate-limited by cooldown.
  Future<void> maybeShowAppOpen() async {
    if (_storage.isFirstTimeUser ||
        _isShowingFullScreenAd ||
        _appOpenAd == null) {
      if (_appOpenAd == null && _initialized) preloadAppOpen();
      return;
    }
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final elapsedSec = (nowMs - _storage.lastAppOpenShownMs) / 1000.0;
    if (elapsedSec < AdConfig.appOpenCooldownSeconds) return;

    final ad = _appOpenAd!;
    _isShowingFullScreenAd = true;
    await _storage.markAppOpenShown();
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        _isShowingFullScreenAd = false;
        ad.dispose();
        _appOpenAd = null;
        preloadAppOpen();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        _isShowingFullScreenAd = false;
        ad.dispose();
        _appOpenAd = null;
        preloadAppOpen();
      },
    );
    await ad.show();
  }

  void dispose() {
    _interstitialAd?.dispose();
    _rewardedAd?.dispose();
    _appOpenAd?.dispose();
    rewardedStatus.dispose();
  }
}
