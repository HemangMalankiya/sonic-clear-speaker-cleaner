import 'package:material_ui/material_ui.dart';

class SituationPreset {
  const SituationPreset({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.frequencyHint,
    required this.durationSeconds,
    required this.icon,
    this.isRewarded = false,
  });

  final String id;
  final String title;
  final String subtitle;
  final String frequencyHint;
  final int durationSeconds;
  final IconData icon;
  final bool isRewarded;

  static const List<SituationPreset> presets = [
    SituationPreset(
      id: 'rain_splash',
      title: 'Rain Splash',
      subtitle: 'Light moisture & mist removal',
      frequencyHint: '175 Hz',
      durationSeconds: 25,
      icon: Icons.umbrella_rounded,
    ),
    SituationPreset(
      id: 'pool_drop',
      title: 'Pool Drop',
      subtitle: 'Full submersion water purge',
      frequencyHint: '148–220 Hz',
      durationSeconds: 40,
      icon: Icons.pool_rounded,
      isRewarded: true,
    ),
    SituationPreset(
      id: 'pocket_dust',
      title: 'Pocket Dust',
      subtitle: 'Fabric lint & muffled grille',
      frequencyHint: '100–800 Hz',
      durationSeconds: 30,
      icon: Icons.cleaning_services_rounded,
    ),
    SituationPreset(
      id: 'earbuds_clean',
      title: 'Earbuds Clean',
      subtitle: 'Safe low-amplitude sweep',
      frequencyHint: '200–1400 Hz',
      durationSeconds: 25,
      icon: Icons.headphones_rounded,
    ),
  ];
}
