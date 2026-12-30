import 'dart:async';

import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:material_ui/material_ui.dart';

import '../config/ad_config.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

enum BannerAdPlacement {
  /// Compact banner (max 56dp height, fallback 320x50) docked ABOVE the floating bottom bar
  /// with clear vertical separation (10dp) to prevent accidental clicks.
  bottomDock,

  /// Clean inline banner card between feature cards/sections inside scrollable content.
  inlineCard,
}

/// Universal, policy-compliant Banner Ad widget for all Android screen sizes.
///
/// - Measures available width dynamically (fallback to `AdSize.banner` 320x50).
/// - Uses exact loaded platform dimensions via `getPlatformAdSize()`.
/// - Owns an isolated `BannerAd` instance per slot (never shared/reused).
/// - Retries automatically with exponential backoff on transient network failures.
/// - Collapses cleanly (`SizedBox.shrink()`) when failed or unloaded.
class BannerAdSlot extends StatefulWidget {
  const BannerAdSlot({
    super.key,
    this.placement = BannerAdPlacement.bottomDock,
    this.horizontalPadding = 0,
    this.verticalMargin = 14,
  });

  const BannerAdSlot.bottomDock({super.key})
      : placement = BannerAdPlacement.bottomDock,
        horizontalPadding = 16,
        verticalMargin = 0;

  const BannerAdSlot.inlineCard({
    super.key,
    this.horizontalPadding = 20,
    this.verticalMargin = 14,
  }) : placement = BannerAdPlacement.inlineCard;

  final BannerAdPlacement placement;
  final double horizontalPadding;
  final double verticalMargin;

  @override
  State<BannerAdSlot> createState() => _BannerAdSlotState();
}

class _BannerAdSlotState extends State<BannerAdSlot> {
  static const int _maxRetries = 3;
  static const List<int> _retryDelaysSeconds = [5, 15, 45];

  BannerAd? _bannerAd;
  bool _isLoaded = false;
  bool _disposed = false;
  bool _startedLoad = false;
  int _retryCount = 0;
  int? _lastMeasuredWidth;
  double _adWidth = 320;
  double _adHeight = 50;
  Timer? _retryTimer;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final rawWidth =
        MediaQuery.sizeOf(context).width - (widget.horizontalPadding * 2);
    final innerPad = widget.placement == BannerAdPlacement.inlineCard ? 16 : 0;
    final availableWidth = (rawWidth - innerPad).truncate().clamp(280, 728);

    if (!_startedLoad || _lastMeasuredWidth != availableWidth) {
      _startedLoad = true;
      _lastMeasuredWidth = availableWidth;
      _retryCount = 0;
      _retryTimer?.cancel();
      _loadBanner(availableWidth);
    }
  }

  Future<void> _loadBanner(int availableWidth, {bool forceStandard = false}) async {
    if (_disposed) return;

    // Dispose any previous instance owned by this slot before creating a fresh one.
    final oldAd = _bannerAd;
    _bannerAd = null;
    if (oldAd != null) {
      await oldAd.dispose();
    }
    if (_disposed) return;

    try {
      final useStandard = forceStandard || availableWidth < 320;
      final AdSize requestedSize;
      final String adUnitId;

      final isBottomDock = widget.placement == BannerAdPlacement.bottomDock;

      if (useStandard) {
        requestedSize = AdSize.banner; // Guaranteed 320x50 compact banner
        adUnitId = isBottomDock
            ? AdConfig.bottomBannerFallbackId
            : AdConfig.inlineBannerFallbackId;
      } else if (isBottomDock) {
        // Strictly capped compact height (56dp max) so it never dominates the viewport
        requestedSize = AdSize.getInlineAdaptiveBannerAdSize(
          availableWidth,
          56,
        );
        adUnitId = AdConfig.bottomBannerId;
      } else {
        // Inline card banner capped cleanly at 68dp for balanced density across screens
        requestedSize = AdSize.getInlineAdaptiveBannerAdSize(
          availableWidth,
          68,
        );
        adUnitId = AdConfig.inlineBannerId;
      }

      late final BannerAd banner;
      banner = BannerAd(
        adUnitId: adUnitId,
        size: requestedSize,
        request: const AdRequest(),
        listener: BannerAdListener(
          onAdLoaded: (Ad ad) async {
            if (_disposed || !mounted) {
              await ad.dispose();
              return;
            }
            final loadedAd = ad as BannerAd;
            final platformSize = await loadedAd.getPlatformAdSize();
            if (_disposed || !mounted) {
              await loadedAd.dispose();
              return;
            }

            final resolvedW = (platformSize?.width ??
                    (loadedAd.size.width > 0 ? loadedAd.size.width : 320))
                .toDouble();
            final resolvedH = (platformSize?.height ??
                    (loadedAd.size.height > 0 ? loadedAd.size.height : 50))
                .toDouble();

            setState(() {
              _bannerAd = loadedAd;
              _adWidth = resolvedW.clamp(1.0, availableWidth.toDouble());
              _adHeight = resolvedH.clamp(
                32.0,
                widget.placement == BannerAdPlacement.bottomDock ? 60.0 : 90.0,
              );
              _isLoaded = true;
              _retryCount = 0;
            });
          },
          onAdFailedToLoad: (Ad ad, LoadAdError error) {
            ad.dispose();
            debugPrint(
              'BannerAdSlot(${widget.placement.name}) failed (${error.code}): ${error.message}',
            );
            if (_disposed || !mounted) return;
            setState(() {
              _bannerAd = null;
              _isLoaded = false;
            });
            _scheduleRetry(availableWidth, fallbackToStandard: !useStandard);
          },
        ),
      );
      await banner.load();
    } catch (e) {
      debugPrint('BannerAdSlot(${widget.placement.name}) load skipped: $e');
      if (!_disposed && mounted) {
        setState(() {
          _bannerAd = null;
          _isLoaded = false;
        });
      }
    }
  }

  void _scheduleRetry(int availableWidth, {required bool fallbackToStandard}) {
    if (_disposed || _retryCount >= _maxRetries) return;
    final delaySec =
        _retryDelaysSeconds[_retryCount.clamp(0, _retryDelaysSeconds.length - 1)];
    _retryCount++;
    _retryTimer?.cancel();
    _retryTimer = Timer(Duration(seconds: delaySec), () {
      if (!_disposed && mounted) {
        _loadBanner(availableWidth, forceStandard: fallbackToStandard);
      }
    });
  }

  @override
  void dispose() {
    _disposed = true;
    _retryTimer?.cancel();
    _bannerAd?.dispose();
    _bannerAd = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_isLoaded || _bannerAd == null) {
      return const SizedBox.shrink();
    }

    final adBox = Center(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: SizedBox(
          width: _adWidth,
          height: _adHeight,
          child: AdWidget(ad: _bannerAd!),
        ),
      ),
    );

    if (widget.placement == BannerAdPlacement.bottomDock) {
      // Compact dock banner placed ABOVE the floating bottom bar with clear 10dp spacing
      return Padding(
        padding: EdgeInsets.fromLTRB(
          widget.horizontalPadding,
          4,
          widget.horizontalPadding,
          10,
        ),
        child: Center(
          heightFactor: 1.0,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.surface.withValues(alpha: 0.96),
              borderRadius: AppRadius.mdAll,
              border: Border.all(color: AppColors.border, width: 1),
              boxShadow: AppShadows.card,
            ),
            child: adBox,
          ),
        ),
      );
    }

    // Inline rounded card banner between feature cards/sections
    return Container(
      margin: EdgeInsets.symmetric(vertical: widget.verticalMargin),
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: AppColors.border, width: 1),
        boxShadow: AppShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 6, bottom: 6),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.surfaceTinted,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: AppColors.primary.withValues(alpha: 0.25),
                ),
              ),
              child: const Text(
                'Ad',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primaryDark,
                ),
              ),
            ),
          ),
          adBox,
        ],
      ),
    );
  }
}
