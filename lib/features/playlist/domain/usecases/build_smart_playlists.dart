import 'package:hive/hive.dart';
import 'package:mero_audio_player/core/constants/hive_boxes.dart';
import 'package:mero_audio_player/core/services/media_query_stats.dart';
import 'package:mero_audio_player/features/music_library/domain/entities/audio_file/audio_file.dart';

import '../entities/smart_playlist/smart_playlist.dart';

class BuildSmartPlaylists {
  static const int recentLimit = 30;
  static const int mostPlayedLimit = 30;

  /// Incremented when play counts change so the cached list is invalidated.
  static int _revision = 0;

  static void invalidateCache() {
    _revision++;
  }

  List<AudioFile>? _cachedLibrary;
  int _cachedRevision = -1;
  List<SmartPlaylist>? _cachedResult;

  List<SmartPlaylist> call(List<AudioFile> library) {
    if (_cachedResult != null &&
        identical(library, _cachedLibrary) &&
        _cachedRevision == _revision) {
      return _cachedResult!;
    }

    MediaQueryStats.smartPlaylistBuilds++;
    final result = <SmartPlaylist>[];

    final playCounts = _loadPlayCounts();

    final mostPlayed = _buildMostPlayed(library, playCounts);
    if (mostPlayed != null) result.add(mostPlayed);

    final recentlyAdded = _buildRecentlyAdded(library);
    if (recentlyAdded != null) result.add(recentlyAdded);

    result.addAll(_buildByGenre(library));

    _cachedLibrary = library;
    _cachedRevision = _revision;
    _cachedResult = result;

    return result;
  }

  /// One read for all play counts instead of a Hive read inside the sort loop.
  Map<int, int> _loadPlayCounts() {
    final Box<dynamic> countsBox = Hive.box(HiveBoxes.playCounts);
    MediaQueryStats.playCountGets++;
    final raw = countsBox.toMap();

    final counts = <int, int>{};
    for (final entry in raw.entries) {
      final key = entry.key;
      final value = entry.value;
      if (key is int && value is int) {
        counts[key] = value;
      }
    }
    return counts;
  }

  SmartPlaylist? _buildMostPlayed(
    List<AudioFile> library,
    Map<int, int> counts,
  ) {
    final played = library.where((a) => (counts[a.id] ?? 0) > 0).toList();
    if (played.isEmpty) return null;

    played.sort((a, b) => (counts[b.id] ?? 0).compareTo(counts[a.id] ?? 0));

    return SmartPlaylist(
      name: 'most_played',
      type: SmartPlaylistType.mostPlayed,
      audios: played.take(mostPlayedLimit).toList(),
    );
  }

  SmartPlaylist? _buildRecentlyAdded(List<AudioFile> library) {
    final withDate = library.where((a) => a.dateAdded != null).toList();
    if (withDate.isEmpty) return null;

    withDate.sort((a, b) => b.dateAdded!.compareTo(a.dateAdded!));

    return SmartPlaylist(
      name: 'recently_added',
      type: SmartPlaylistType.recentlyAdded,
      audios: withDate.take(recentLimit).toList(),
    );
  }

  List<SmartPlaylist> _buildByGenre(List<AudioFile> library) {
    final genres = <String, List<AudioFile>>{};

    for (final a in library) {
      final genre = _normalizedGenre(a.genre);
      if (genre == null) continue;
      genres.putIfAbsent(genre, () => []).add(a);
    }

    final names = genres.keys.toList()..sort((a, b) => a.compareTo(b));

    return names
        .map(
          (name) => SmartPlaylist(
            name: name,
            type: SmartPlaylistType.genre,
            audios: genres[name]!,
          ),
        )
        .toList();
  }

  String? _normalizedGenre(String? genre) {
    if (genre == null) return null;
    final trimmed = genre.trim();
    if (trimmed.isEmpty) return null;
    if (trimmed.toLowerCase() == '<unknown>') return null;
    return trimmed;
  }
}
