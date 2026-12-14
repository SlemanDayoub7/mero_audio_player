import 'package:mero_audio_player/features/music_library/domain/entities/audio_file/audio_file.dart';

/// Immutable data prepared during startup and consumed by lazy blocs.
class AppStartupData {
  const AppStartupData({
    required this.library,
    required this.initialQueue,
    required this.initialIndex,
  });

  final List<AudioFile> library;
  final List<AudioFile> initialQueue;
  final int? initialIndex;
}
