// features/music_library/domain/usecases/sort_audio_files.dart
import 'package:mero_audio_player/core/services/media_query_stats.dart';
import 'package:mero_audio_player/features/music_library/domain/entities/audio_file/audio_file.dart';
import 'package:on_audio_query/on_audio_query.dart';

class SortAudioFiles {
  List<AudioFile> call({
    required List<AudioFile> audios,
    required SongSortType sortType,
    required OrderType orderType,
  }) {
    MediaQueryStats.sortCalls++;

    List<AudioFile> sortedList;
    switch (sortType) {
      case SongSortType.ARTIST:
        MediaQueryStats.sortLowercaseOps += audios.length;
        sortedList = _sortByString(
          audios,
          (audio) => audio.artistOrUnknown.toLowerCase(),
        );
        break;
      case SongSortType.DATE_ADDED:
        sortedList = List<AudioFile>.from(audios);
        sortedList.sort((a, b) {
          MediaQueryStats.sortComparatorCalls++;
          return (a.dateAdded ?? 0).compareTo(b.dateAdded ?? 0);
        });
        break;
      case SongSortType.TITLE:
        MediaQueryStats.sortLowercaseOps += audios.length;
        sortedList = _sortByString(
          audios,
          (audio) => audio.title.toLowerCase(),
        );
        break;
      case SongSortType.ALBUM:
        MediaQueryStats.sortLowercaseOps += audios.length;
        sortedList = _sortByString(
          audios,
          (audio) => audio.albumOrUnknown.toLowerCase(),
        );
        break;
      case SongSortType.DURATION:
        sortedList = List<AudioFile>.from(audios);
        sortedList.sort((a, b) {
          MediaQueryStats.sortComparatorCalls++;
          return (a.duration ?? 0).compareTo(b.duration ?? 0);
        });
        break;
      case SongSortType.SIZE:
        sortedList = List<AudioFile>.from(audios);
        sortedList.sort((a, b) {
          MediaQueryStats.sortComparatorCalls++;
          return (a.size ?? 0).compareTo(b.size ?? 0);
        });
        break;
      case SongSortType.DISPLAY_NAME:
        sortedList = List<AudioFile>.from(audios);
        break;
    }

    if (orderType == OrderType.DESC_OR_GREATER) {
      sortedList = sortedList.reversed.toList();
    }

    return sortedList;
  }

  /// Lowercases the sort key once per song, then sorts on the prepared keys.
  List<AudioFile> _sortByString(
    List<AudioFile> audios,
    String Function(AudioFile) keyOf,
  ) {
    final decorated = <({AudioFile audio, String key})>[
      for (final audio in audios) (audio: audio, key: keyOf(audio)),
    ];

    decorated.sort((a, b) {
      MediaQueryStats.sortComparatorCalls++;
      return a.key.compareTo(b.key);
    });

    return [for (final entry in decorated) entry.audio];
  }
}
