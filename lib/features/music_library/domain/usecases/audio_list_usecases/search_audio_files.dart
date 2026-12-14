import 'package:mero_audio_player/core/services/media_query_stats.dart';
import 'package:mero_audio_player/features/music_library/domain/entities/audio_file/audio_file.dart';
import 'package:mero_audio_player/features/music_library/domain/repositories/audio_repository.dart';

/// A lowercase search index computed once per song and reused
/// across search keystrokes instead of lowercasing three strings every time.
class _SearchIndex {
  const _SearchIndex(this.title, this.artist, this.album);

  final String title;
  final String artist;
  final String album;
}

class SearchAudioFiles {
  SearchAudioFiles(AudioRepository audioRepository);

  static final Expando<_SearchIndex> _indexes = Expando<_SearchIndex>();

  List<AudioFile> call({
    required List<AudioFile> audios,
    required String query,
  }) {
    MediaQueryStats.searchCalls++;

    // No need to scan the whole library for an empty query.
    if (query.isEmpty) return audios;

    final lowercaseQuery = query.toLowerCase();
    final results = <AudioFile>[];

    for (final audio in audios) {
      MediaQueryStats.searchItems++;

      var index = _indexes[audio];
      if (index == null) {
        MediaQueryStats.searchLowercaseOps += 3;
        index = _SearchIndex(
          audio.title.toLowerCase(),
          audio.artistOrUnknown.toLowerCase(),
          audio.albumOrUnknown.toLowerCase(),
        );
        _indexes[audio] = index;
      }

      if (index.title.contains(lowercaseQuery) ||
          index.artist.contains(lowercaseQuery) ||
          index.album.contains(lowercaseQuery)) {
        results.add(audio);
      }
    }

    return results;
  }
}
