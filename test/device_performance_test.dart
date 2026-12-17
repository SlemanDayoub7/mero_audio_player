import 'package:flutter_test/flutter_test.dart';
import 'package:mero_audio_player/core/performance/device_performance.dart';

void main() {
  group('DevicePerformance.shouldReduceMotion', () {
    test('reduces motion on Android 8 and 9', () {
      expect(
        DevicePerformance.shouldReduceMotion(
          sdkInt: 26,
          isLowRamDevice: false,
          memoryClassMb: 512,
        ),
        isTrue,
      );
      expect(
        DevicePerformance.shouldReduceMotion(
          sdkInt: 28,
          isLowRamDevice: false,
          memoryClassMb: 512,
        ),
        isTrue,
      );
    });

    test('reduces motion on low-RAM or low-memory-class devices', () {
      expect(
        DevicePerformance.shouldReduceMotion(
          sdkInt: 33,
          isLowRamDevice: true,
          memoryClassMb: 512,
        ),
        isTrue,
      );
      expect(
        DevicePerformance.shouldReduceMotion(
          sdkInt: 33,
          isLowRamDevice: false,
          memoryClassMb: 192,
        ),
        isTrue,
      );
      expect(
        DevicePerformance.shouldReduceMotion(
          sdkInt: 31,
          isLowRamDevice: false,
          memoryClassMb: 256,
        ),
        isTrue,
      );
    });

    test('keeps animations on capable Android devices', () {
      expect(
        DevicePerformance.shouldReduceMotion(
          sdkInt: 33,
          isLowRamDevice: false,
          memoryClassMb: 512,
        ),
        isFalse,
      );
      expect(
        DevicePerformance.shouldReduceMotion(
          sdkInt: 33,
          isLowRamDevice: false,
          memoryClassMb: 384,
        ),
        isFalse,
      );
    });

    test('does not reduce motion when the platform profile is unavailable', () {
      expect(
        DevicePerformance.shouldReduceMotion(
          sdkInt: 0,
          isLowRamDevice: false,
          memoryClassMb: 0,
        ),
        isFalse,
      );
    });
  });
}
