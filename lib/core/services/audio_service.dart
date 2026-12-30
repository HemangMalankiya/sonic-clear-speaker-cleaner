import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../models/cleaning_mode.dart';

class VolumeStatus {
  const VolumeStatus({
    required this.current,
    required this.max,
    required this.percent,
    required this.isOptimal,
  });

  final int current;
  final int max;
  final int percent;
  final bool isOptimal;

  factory VolumeStatus.fromMap(Map<dynamic, dynamic>? map) {
    if (map == null) {
      return const VolumeStatus(
        current: 12,
        max: 15,
        percent: 80,
        isOptimal: true,
      );
    }
    return VolumeStatus(
      current: (map['current'] as num?)?.toInt() ?? 10,
      max: (map['max'] as num?)?.toInt() ?? 15,
      percent: (map['percent'] as num?)?.toInt() ?? 67,
      isOptimal: map['isOptimal'] == true,
    );
  }
}

class AudioTelemetry {
  const AudioTelemetry({
    this.isPlaying = false,
    this.mode = 'water_eject',
    this.frequency = 165.0,
    this.progress = 0.0,
    this.elapsedSeconds = 0.0,
    this.durationSeconds = 30,
    this.amplitude = 0.0,
    this.channel = 'both',
    this.outputTarget = 'bottom',
    this.completedEvent = false,
  });

  final bool isPlaying;
  final String mode;
  final double frequency;
  final double progress;
  final double elapsedSeconds;
  final int durationSeconds;
  final double amplitude;
  final String channel;
  final String outputTarget;
  final bool completedEvent;

  factory AudioTelemetry.fromMap(Map<dynamic, dynamic> map) {
    return AudioTelemetry(
      isPlaying: map['isPlaying'] == true,
      mode: (map['mode'] ?? 'water_eject').toString(),
      frequency: (map['frequency'] as num?)?.toDouble() ?? 165.0,
      progress: (map['progress'] as num?)?.toDouble() ?? 0.0,
      elapsedSeconds: (map['elapsedSeconds'] as num?)?.toDouble() ?? 0.0,
      durationSeconds: (map['durationSeconds'] as num?)?.toInt() ?? 30,
      amplitude: (map['amplitude'] as num?)?.toDouble() ?? 0.0,
      channel: (map['channel'] ?? 'both').toString(),
      outputTarget: (map['outputTarget'] ?? 'bottom').toString(),
      completedEvent: map['event'] == 'completed',
    );
  }
}

class DecibelReading {
  const DecibelReading({
    this.db = 0,
    this.min = 0,
    this.max = 0,
    this.avg = 0,
    this.isActive = false,
  });

  final double db;
  final double min;
  final double max;
  final double avg;
  final bool isActive;

  factory DecibelReading.fromMap(Map<dynamic, dynamic> map) {
    return DecibelReading(
      db: (map['db'] as num?)?.toDouble() ?? 0,
      min: (map['min'] as num?)?.toDouble() ?? 0,
      max: (map['max'] as num?)?.toDouble() ?? 0,
      avg: (map['avg'] as num?)?.toDouble() ?? 0,
      isActive: map['isActive'] == true,
    );
  }
}

/// Bridge to the native Android AudioTrack / AudioRecord audio engines.
class AudioService {
  static const MethodChannel _control =
      MethodChannel('com.lmdevops.sonicclear/audio');
  static const EventChannel _audioEvents =
      EventChannel('com.lmdevops.sonicclear/audio_events');
  static const EventChannel _meterEvents =
      EventChannel('com.lmdevops.sonicclear/meter_events');

  Stream<AudioTelemetry>? _cachedAudioStream;
  Stream<DecibelReading>? _cachedMeterStream;

  Stream<AudioTelemetry> get audioStream {
    _cachedAudioStream ??= _audioEvents
        .receiveBroadcastStream()
        .where((event) => event is Map)
        .map((event) => AudioTelemetry.fromMap(event as Map))
        .handleError((Object error) {
      debugPrint('AudioService stream error: $error');
    });
    return _cachedAudioStream!;
  }

  Stream<DecibelReading> get meterStream {
    _cachedMeterStream ??= _meterEvents
        .receiveBroadcastStream()
        .where((event) => event is Map)
        .map((event) => DecibelReading.fromMap(event as Map));
    return _cachedMeterStream!;
  }

  Future<VolumeStatus> getVolumeStatus() async {
    try {
      final res = await _control.invokeMethod<dynamic>('getVolumeStatus');
      return VolumeStatus.fromMap(res as Map?);
    } on MissingPluginException {
      return VolumeStatus.fromMap(null);
    } catch (_) {
      return VolumeStatus.fromMap(null);
    }
  }

  Future<bool> setOptimalVolume() async {
    try {
      return await _control.invokeMethod<bool>('setOptimalVolume') ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<void> startSweepMode({
    required String modeId,
    required int durationSeconds,
    required SpeakerTarget target,
    required bool vibrate,
  }) async {
    try {
      await _control.invokeMethod('startSweepMode', {
        'mode': modeId,
        'durationSeconds': durationSeconds,
        'outputTarget': target.channelValue,
        'vibrate': vibrate,
      });
    } on MissingPluginException {
      debugPrint('Native audio engine unavailable in this environment.');
    }
  }

  Future<void> startManualTone({
    required double frequency,
    required WaveformType waveform,
    required String channel,
    required SpeakerTarget target,
    required bool vibrate,
  }) async {
    try {
      await _control.invokeMethod('startManualTone', {
        'frequency': frequency,
        'waveform': waveform.channelValue,
        'channel': channel,
        'outputTarget': target.channelValue,
        'vibrate': vibrate,
      });
    } on MissingPluginException {
      debugPrint('Native audio engine unavailable in this environment.');
    }
  }

  Future<void> updateManualParams({
    double? frequency,
    WaveformType? waveform,
    String? channel,
    SpeakerTarget? target,
    bool? vibrate,
  }) async {
    try {
      await _control.invokeMethod('updateManualParams', {
        'frequency': ?frequency,
        'waveform': ?waveform?.channelValue,
        'channel': ?channel,
        'outputTarget': ?target?.channelValue,
        'vibrate': ?vibrate,
      });
    } catch (_) {
      // Safe no-op if channel not active
    }
  }

  Future<void> startStereoTest({
    required String channel,
    double frequency = 440.0,
  }) async {
    try {
      await _control.invokeMethod('startStereoTest', {
        'channel': channel,
        'frequency': frequency,
      });
    } on MissingPluginException {
      debugPrint('Native audio engine unavailable in this environment.');
    }
  }

  Future<void> stopAudio() async {
    try {
      await _control.invokeMethod('stopAudio');
    } catch (_) {
      // Safe cleanup
    }
  }

  Future<bool> startDecibelMeter() async {
    try {
      return await _control.invokeMethod<bool>('startDecibelMeter') ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<void> stopDecibelMeter() async {
    try {
      await _control.invokeMethod('stopDecibelMeter');
    } catch (_) {
      // Safe cleanup
    }
  }
}
