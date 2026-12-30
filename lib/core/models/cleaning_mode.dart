import 'package:material_ui/material_ui.dart';

enum SpeakerTarget {
  bottom('bottom'),
  top('top');

  const SpeakerTarget(this.channelValue);
  final String channelValue;
}

enum WaveformType {
  sine('sine', 'Sine'),
  square('square', 'Square'),
  triangle('triangle', 'Triangle'),
  sawtooth('sawtooth', 'Sawtooth');

  const WaveformType(this.channelValue, this.label);
  final String channelValue;
  final String label;
}

enum CleaningMode {
  waterEject(
    id: 'water_eject',
    titleKey: 'mode_water_title',
    subtitleKey: 'mode_water_sub',
    freqRangeLabel: '165 Hz pulse',
    durationSeconds: 30,
    icon: Icons.water_drop_rounded,
    requiresRewardedUnlock: false,
  ),
  dustRemove(
    id: 'dust_remove',
    titleKey: 'mode_dust_title',
    subtitleKey: 'mode_dust_sub',
    freqRangeLabel: '100–800 Hz',
    durationSeconds: 30,
    icon: Icons.air_rounded,
    requiresRewardedUnlock: false,
  ),
  deepClean(
    id: 'deep_clean',
    titleKey: 'mode_deep_title',
    subtitleKey: 'mode_deep_sub',
    freqRangeLabel: '130–2400 Hz',
    durationSeconds: 45,
    icon: Icons.graphic_eq_rounded,
    requiresRewardedUnlock: false,
  ),
  ultraClean(
    id: 'ultra_clean',
    titleKey: 'mode_ultra_title',
    subtitleKey: 'mode_ultra_sub',
    freqRangeLabel: '85–4500 Hz',
    durationSeconds: 60,
    icon: Icons.waves_rounded,
    requiresRewardedUnlock: true,
  );

  const CleaningMode({
    required this.id,
    required this.titleKey,
    required this.subtitleKey,
    required this.freqRangeLabel,
    required this.durationSeconds,
    required this.icon,
    required this.requiresRewardedUnlock,
  });

  final String id;
  final String titleKey;
  final String subtitleKey;
  final String freqRangeLabel;
  final int durationSeconds;
  final IconData icon;
  final bool requiresRewardedUnlock;

  static CleaningMode fromId(String id) {
    return CleaningMode.values.firstWhere(
      (m) => m.id == id,
      orElse: () => CleaningMode.waterEject,
    );
  }
}
