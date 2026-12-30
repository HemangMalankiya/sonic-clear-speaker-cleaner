import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/models/cleaning_mode.dart';
import '../../core/services/app_providers.dart';
import '../../core/services/audio_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/section_card.dart';

/// Manual Frequency Generator with smooth logarithmic slider (20 Hz - 20,000 Hz),
/// 4 true waveforms (Sine, Square, Triangle, Sawtooth), and Vibration + Sound Sync.
class FrequencyGeneratorCard extends ConsumerStatefulWidget {
  const FrequencyGeneratorCard({super.key});

  @override
  ConsumerState<FrequencyGeneratorCard> createState() =>
      _FrequencyGeneratorCardState();
}

class _FrequencyGeneratorCardState
    extends ConsumerState<FrequencyGeneratorCard> {
  double _sliderPos = 0.35; // 0..1 mapped logarithmically to 20..20000 Hz
  WaveformType _waveform = WaveformType.sine;
  bool _vibrateSync = false;
  bool _isPlaying = false;
  late final AudioService _audioService;

  @override
  void initState() {
    super.initState();
    _audioService = ref.read(audioServiceProvider);
  }

  double get _frequency => _posToHz(_sliderPos);

  static double _posToHz(double pos) {
    // Logarithmic scale feels natural across human hearing (20 Hz to 20 kHz)
    final hz = 20.0 * _pow10(pos * 3.0);
    return hz.clamp(20.0, 20000.0);
  }

  static double _hzToPos(double hz) {
    final ratio = (hz.clamp(20.0, 20000.0) / 20.0);
    return (_log10(ratio) / 3.0).clamp(0.0, 1.0);
  }

  static double _pow10(double x) {
    // 10^x = e^(x * ln(10))
    const ln10 = 2.302585092994046;
    return _exp(x * ln10);
  }

  static double _log10(double x) {
    const ln10 = 2.302585092994046;
    return _ln(x) / ln10;
  }

  static double _exp(double x) {
    // Fast accurate Taylor/range-reduced exp avoiding extra import clutter
    return _dartExp(x);
  }

  static double _ln(double x) => _dartLn(x);

  Future<void> _togglePlayback() async {
    final audio = _audioService;
    if (_isPlaying) {
      await audio.stopAudio();
      setState(() => _isPlaying = false);
      return;
    }
    setState(() => _isPlaying = true);
    await audio.startManualTone(
      frequency: _frequency,
      waveform: _waveform,
      channel: 'both',
      target: SpeakerTarget.bottom,
      vibrate: _vibrateSync,
    );
  }

  void _onFrequencyChanged(double newPos) {
    setState(() => _sliderPos = newPos);
    if (_isPlaying) {
      _audioService.updateManualParams(frequency: _frequency);
    }
  }

  void _setQuickHz(double hz) {
    setState(() => _sliderPos = _hzToPos(hz));
    if (_isPlaying) {
      _audioService.updateManualParams(frequency: hz);
    }
  }

  void _onWaveformSelected(WaveformType wave) {
    setState(() => _waveform = wave);
    if (_isPlaying) {
      _audioService.updateManualParams(waveform: wave);
    }
  }

  void _onVibrateToggled(bool value) {
    setState(() => _vibrateSync = value);
    if (_isPlaying) {
      _audioService.updateManualParams(vibrate: value);
    }
  }

  @override
  void dispose() {
    if (_isPlaying) {
      _audioService.stopAudio();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final hz = _frequency.round();

    return SectionCard(
      padding: AppSpacing.cardPaddingLarge,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.t('manual_freq_title'),
                      style: AppTypography.titleLarge,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      l10n.t('manual_freq_sub'),
                      style: AppTypography.bodySmall,
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: _isPlaying
                      ? AppColors.surfaceTinted
                      : AppColors.surfaceMuted,
                  borderRadius: AppRadius.smAll,
                ),
                child: Text(
                  '$hz Hz',
                  style: AppTypography.metricMedium.copyWith(
                    fontSize: 18,
                    color: _isPlaying
                        ? AppColors.primaryDark
                        : AppColors.inkPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Smooth logarithmic frequency slider
          Slider(
            value: _sliderPos,
            min: 0,
            max: 1,
            onChanged: _onFrequencyChanged,
          ),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final preset in const [165.0, 440.0, 1000.0, 8000.0])
                InkWell(
                  borderRadius: AppRadius.smAll,
                  onTap: () => _setQuickHz(preset),
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    child: Text(
                      preset >= 1000
                          ? '${(preset / 1000).toInt()} kHz'
                          : '${preset.toInt()} Hz',
                      style: AppTypography.bodySmall.copyWith(
                        color: (hz - preset).abs() < 15
                            ? AppColors.primaryDark
                            : AppColors.inkTertiary,
                        fontWeight: FontWeight.w600,
                        fontFeatures: AppTypography.tabular,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),

          // Waveform selector chips
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: WaveformType.values.map((wave) {
              final selected = _waveform == wave;
              return ChoiceChip(
                label: Text(wave.label),
                selected: selected,
                showCheckmark: false,
                selectedColor: AppColors.surfaceTinted,
                backgroundColor: AppColors.surfaceMuted,
                side: BorderSide(
                  color: selected ? AppColors.primary : AppColors.border,
                ),
                labelStyle: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: selected
                      ? AppColors.primaryDark
                      : AppColors.inkSecondary,
                ),
                onSelected: (_) => _onWaveformSelected(wave),
              );
            }).toList(),
          ),
          const SizedBox(height: 12),

          // Vibration + Sound sync toggle
          Row(
            children: [
              const Icon(
                Icons.vibration_rounded,
                size: 19,
                color: AppColors.inkSecondary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.t('vibration_sync'),
                  style: AppTypography.bodyMedium.copyWith(
                    color: AppColors.inkPrimary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              Switch(
                value: _vibrateSync,
                onChanged: _onVibrateToggled,
              ),
            ],
          ),
          const SizedBox(height: 12),

          ElevatedButton.icon(
            onPressed: _togglePlayback,
            style: ElevatedButton.styleFrom(
              backgroundColor:
                  _isPlaying ? AppColors.danger : AppColors.accent,
            ),
            icon: Icon(
              _isPlaying ? Icons.stop_rounded : Icons.graphic_eq_rounded,
              size: 20,
            ),
            label: Text(
              _isPlaying ? l10n.t('stop_tone') : l10n.t('play_tone'),
            ),
          ),
        ],
      ),
    );
  }
}

double _dartExp(double x) {
  // Series expansion with squaring for clean dependency-free math
  var n = 0;
  var y = x;
  while (y.abs() > 1.0) {
    y /= 2.0;
    n++;
  }
  var sum = 1.0;
  var term = 1.0;
  for (var i = 1; i <= 12; i++) {
    term *= y / i;
    sum += term;
  }
  for (var i = 0; i < n; i++) {
    sum *= sum;
  }
  return sum;
}

double _dartLn(double x) {
  if (x <= 0) return 0;
  var val = x;
  var k = 0;
  while (val > 2.0) {
    val /= 2.0;
    k++;
  }
  while (val < 0.5) {
    val *= 2.0;
    k--;
  }
  final t = (val - 1.0) / (val + 1.0);
  final t2 = t * t;
  var term = t;
  var sum = 0.0;
  for (var i = 1; i <= 19; i += 2) {
    sum += term / i;
    term *= t2;
  }
  const ln2 = 0.6931471805599453;
  return 2.0 * sum + k * ln2;
}
