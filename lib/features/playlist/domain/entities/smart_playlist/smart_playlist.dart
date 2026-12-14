import 'package:mero_audio_player/features/music_library/domain/entities/audio_file/audio_file.dart';

enum SmartPlaylistType { mostPlayed, recentlyAdded, genre }

class SmartPlaylist {
  final String name;
  final SmartPlaylistType type;
  final List<AudioFile> audios;

  const SmartPlaylist({
    required this.name,
    required this.type,
    required this.audios,
  });
}