import 'package:hive/hive.dart';
import 'package:mero_audio_player/core/constants/hive_boxes.dart';
import 'package:mero_audio_player/features/music_library/domain/entities/audio_file/audio_file.dart';

import '../entities/smart_playlist/smart_playlist.dart';

class BuildSmartPlaylists {
  static const int recentLimit = 30;
  static const int mostPlayedLimit = 30;

  List<SmartPlaylist> call(List<AudioFile> library) {
    final List<SmartPlaylist> result = [];

    final mostPlayed = _buildMostPlayed(library);
    if (mostPlayed != null) result.add(mostPlayed);

    final recentlyAdded = _buildRecentlyAdded(library);
    if (recentlyAdded != null) result.add(recentlyAdded);

    result.addAll(_buildByGenre(library));

    return result;
  }

  SmartPlaylist? _buildMostPlayed(List<AudioFile> library) {
    final Box<dynamic> countsBox = Hive.box(HiveBoxes.playCounts);
    final played = library
        .where((a) => (countsBox.get(a.id) ?? 0) > 0)
        .toList();

    if (played.isEmpty) return null;

    played.sort(
      (a, b) => (countsBox.get(b.id) ?? 0).compareTo(countsBox.get(a.id) ?? 0),
    );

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