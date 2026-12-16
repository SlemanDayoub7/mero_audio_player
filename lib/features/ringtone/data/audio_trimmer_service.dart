import 'dart:io';

import 'package:flutter/services.dart';

class WaveformData {
  final List<double> peaks;
  final int durationMs;

  const WaveformData({required this.peaks, required this.durationMs});
}

enum ToneType { ringtone, alarm, notification }

class AudioTrimmerService {
  static const MethodChannel _channel = MethodChannel(
    'com.sleman.mero_audio_player/audio_trimmer',
  );

  Future<int> getSdkInt() async {
    try {
      return await _channel.invokeMethod<int>('getSdkInt') ?? 0;
    } on PlatformException {
      return 0;
    } on MissingPluginException {
      return 0;
    }
  }

  Future<bool> hasWriteSettings() async {
    try {
      return await _channel.invokeMethod<bool>('hasWriteSettings') ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  Future<bool> openWriteSettings() async {
    try {
      return await _channel.invokeMethod<bool>('openWriteSettings') ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  Future<WaveformData?> analyzeWaveform(
    String inputPath, {
    int buckets = 120,
  }) async {
    try {
      final result = await _channel.invokeMapMethod<String, dynamic>(
        'analyzeWaveform',
        {'inputPath': inputPath, 'buckets': buckets},
      );
      if (result == null) return null;
      final peaksRaw = result['peaks'];
      final peaks = <double>[];
      if (peaksRaw is List) {
        for (final value in peaksRaw) {
          if (value is num) {
            peaks.add(value.toDouble().clamp(0.0, 1.0));
          }
        }
      }
      final durationMs = (result['durationMs'] as num?)?.toInt() ?? 0;
      if (peaks.isEmpty) return null;
      return WaveformData(peaks: peaks, durationMs: durationMs);
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  Future<String?> trimAudio({
    required String inputPath,
    required int startMs,
    required int endMs,
    String? name,
  }) async {
    try {
      final path = await _channel.invokeMethod<String>('trimAudio', {
        'inputPath': inputPath,
        'startMs': startMs,
        'endMs': endMs,
        if (name != null) 'name': name,
      });
      if (path == null || path.isEmpty) return null;
      final file = File(path);
      if (!await file.exists() || await file.length() <= 44) return null;
      return path;
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  Future<String?> saveToMusic({
    required String inputPath,
    required String fileName,
  }) async {
    try {
      return await _channel.invokeMethod<String>('saveToMusic', {
        'inputPath': inputPath,
        'fileName': fileName,
      });
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  Future<bool> setDefaultTone({
    required String inputPath,
    required String fileName,
    required ToneType type,
  }) async {
    try {
      final result = await _channel.invokeMethod<bool>('setDefaultTone', {
        'inputPath': inputPath,
        'fileName': fileName,
        'type': type.name,
      });
      return result ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }
}
