import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Selects a lighter animation profile on low-end Android devices.
///
/// Full-screen Lottie animations are vector-heavy and are repainted on the
/// UI thread. On old or low-memory devices they compete with list scrolling
/// and playback controls, so decorative loops are disabled there.
class DevicePerformance {
  DevicePerformance._();

  static const MethodChannel _channel = MethodChannel(
    'com.sleman.mero_audio_player/device_performance',
  );

  /// Useful for checking the reduced-motion path on a newer test device:
  /// `flutter run --dart-define=FORCE_REDUCED_MOTION=true`
  static const bool _forceReducedMotion = bool.fromEnvironment(
    'FORCE_REDUCED_MOTION',
  );

  static bool _reducedMotion = false;

  /// Frame rate used for the full-screen Lottie background on capable devices.
  static const double lottieFps = 24;

  /// True when decorative animations should stay static.
  static bool get reducedMotion => _reducedMotion || _forceReducedMotion;

  /// Reads the Android performance profile once during app startup.
  static Future<void> detect() async {
    if (!Platform.isAndroid) return;

    try {
      final profile = await _channel.invokeMapMethod<String, dynamic>(
        'getProfile',
      );
      final sdkInt = profile?['sdkInt'] as int? ?? 0;
      final isLowRamDevice = profile?['isLowRamDevice'] as bool? ?? false;
      final memoryClassMb = profile?['memoryClassMb'] as int? ?? 0;

      _reducedMotion = shouldReduceMotion(
        sdkInt: sdkInt,
        isLowRamDevice: isLowRamDevice,
        memoryClassMb: memoryClassMb,
      );
    } on MissingPluginException {
      _reducedMotion = false;
    } on PlatformException {
      _reducedMotion = false;
    } catch (error) {
      debugPrint('DevicePerformance.detect failed: $error');
      _reducedMotion = false;
    }
  }

  @visibleForTesting
  static bool shouldReduceMotion({
    required int sdkInt,
    required bool isLowRamDevice,
    required int memoryClassMb,
  }) {
    if (sdkInt <= 0) return false;

    return sdkInt <= 28 ||
        isLowRamDevice ||
        (memoryClassMb > 0 && memoryClassMb <= 256);
  }
}
