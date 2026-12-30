# SonicClear: Speaker & Water Eject

A clean, production-ready Flutter Android utility (`com.lmdevops.sonicclear`) for ejecting trapped water, loosening speaker dust, testing stereo channels, generating manual frequencies, and monitoring ambient decibels.

## Features

- **Real Native Android Audio Engine (`Kotlin AudioTrack`)**
  - Sample-accurate continuous phase oscillator (zero clicks/pops on slider drag or sweep)
  - 4 true waveforms: **Sine**, **Square**, **Triangle**, **Sawtooth**
  - Tuned acoustic sweeps:
    - **Water Eject** (165 Hz pulsed wave, 30s)
    - **Dust Remove** (100–800 Hz resonance sweep, 30s)
    - **Deep Clean** (130–2400 Hz multi-band sweep, 45s)
    - **Ultra Restore** (85–4500 Hz 4-phase sweep, 60s — optional Rewarded Ad unlock)
  - **Main Speaker vs. Top Earpiece** native audio routing (`AudioManager` / communication device)
  - **Stereo L/R/Both** channel testing
  - **Vibration + Sound Sync** via `VibratorManager` / `VibrationEffect`
  - Audio focus handling + live volume detection & 90% quick boost
- **Competitive Extra Tools**
  - Real-time **Decibel (dB) Meter** powered by native Android `AudioRecord` with clear mic permission rationale
  - **Speaker Health Check** with calibrated 120 Hz / 600 Hz / 3200 Hz tones & checklist
  - **Smart Situation Presets** (Rain Splash, Pool Drop, Pocket Dust, Earbuds Clean)
- **Strict First-Time Flow & 9-Language Localization**
  - Splash Screen (animated soundwave logo + AdMob/UMP preload)
  - 3-Screen Onboarding (first-time users only)
  - Language Selection (English, Hindi, Gujarati, Spanish, Portuguese, Arabic RTL, Indonesian, French, German)
  - 4-Tab Main App (`Clean`, `Tools`, `History`, `Settings`)
- **Balanced AdMob Monetization (`google_mobile_ads`)**
  - Centralized Google **Test Ad Unit IDs** in `lib/core/config/ad_config.dart`
  - Anchored adaptive Banner (docked cleanly above bottom navigation)
  - Frequency-capped Interstitial (max 1 every 2 completed sessions or 180s cooldown)
  - Optional Rewarded Ads for Ultra Restore & Pool Drop presets
  - Respectful App Open ad with cooldown (skipped during onboarding)
  - UMP/GDPR consent scaffolding

## Architecture

Feature-first layout with Riverpod state management:

```
lib/
├── core/
│   ├── config/          # AdConfig (test IDs, caps, links)
│   ├── localization/    # 9-language AppLocalizations + Arabic RTL
│   ├── models/          # CleaningMode, CleaningRecord, SituationPreset, AppLanguage
│   ├── services/        # StorageService, AudioService, AdService, Riverpod providers
│   ├── theme/           # Centralized tokens (AppColors, AppTypography, AppSpacing, AppTheme)
│   └── widgets/         # AcousticWaveRing, SectionCard, BannerAdSlot
└── features/
    ├── splash/          # Animated logo + AdMob init + strict routing
    ├── onboarding/      # 3 custom-illustrated slides
    ├── language/        # 9-language selector (first-run + Settings)
    ├── shell/           # 4-tab NavigationBar + adaptive BannerAdSlot
    ├── cleaner/         # Auto Clean home screen + success dialog
    ├── tools/           # Frequency Generator, Stereo Test, dB Meter, Health Check, Presets
    ├── history/         # Cleaning log, reminder toggle, Do's & Don'ts checklist
    └── settings/        # Language, haptics, safety prompt, share, rate, privacy, IAP hook
```

## Build & Release Setup

```bash
flutter pub get
dart run flutter_launcher_icons
flutter analyze
flutter test
flutter build apk --debug
flutter build appbundle --release
```

### Before Publishing to Google Play
1. Copy `android/key.properties.example` to `android/key.properties` and add your upload keystore credentials.
2. Replace the AdMob **TEST** Application ID in `android/app/src/main/AndroidManifest.xml`.
3. Replace the AdMob **TEST** Ad Unit IDs in `lib/core/config/ad_config.dart`.
4. Privacy Policy URL is set to `https://sites.google.com/view/sonicclear-speaker-water-eject/home` in `lib/core/config/ad_config.dart`.
5. Configure your GDPR/CPRA message in AdMob Console → **Privacy & messaging**.
6. Complete Play Console Data Safety form (declare `RECORD_AUDIO` for on-device dB metering and AdMob SDK data types).

## License
Proprietary — LMDevOps (`com.lmdevops.sonicclear`).
