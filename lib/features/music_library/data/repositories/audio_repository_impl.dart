import 'dart:async';

import 'package:mero_audio_player/core/preferences/sort_preferences.dart';
import 'package:mero_audio_player/core/services/artwork_cache_service.dart';
import 'package:mero_audio_player/core/services/media_query_stats.dart';
import 'package:on_audio_query/on_audio_query.dart';
import '../../domain/entities/audio_file/audio_file.dart';
import '../../domain/repositories/audio_repository.dart';

class AudioRepositoryImpl implements AudioRepository {
  AudioRepositoryImpl({SortPreferences? sortPreferences})
    : _sortPreferences = sortPreferences ?? SortPreferences();

  final OnAudioQuery _audioQuery = OnAudioQuery();
  final ArtworkCacheService _artworkCache = ArtworkCacheService.instance;
  final SortPreferences _sortPreferences;

  bool _firstRun = true;

  // Folders you want to exclude (no trailing slash, lower-case for consistency)
  final List<String> _excludedFolders = [];

  /// The permission result is cached for the session instead of asking the platform on every query.
  bool _permissionGranted = false;

  /// IDs from the last fetched library, reused by prefetchArtworks without a second query.
  List<int>? _cachedSongIds;

  // Helper to check if path belongs to excluded folder
  bool _isExcluded(String? path) {
    if (path == null) return false;
    final lowerPath = path.toLowerCase();
    return _excludedFolders.any((excluded) => lowerPath.contains(excluded));
  }

  bool _isOpus(SongModel song) => song.fileExtension == 'opus';

  Future<void> _ensurePermission() async {
    if (_permissionGranted) return;

    MediaQueryStats.permissionStatus++;
    var granted = await _audioQuery.permissionsStatus();
    if (!granted) {
      MediaQueryStats.permissionRequest++;
      granted = await _audioQuery.permissionsRequest();
      if (!granted) throw Exception('Permission denied');
    }
    _permissionGranted = true;
  }

  /// Converts MediaStore songs into app entities with the cached artwork path.
  List<AudioFile> _toAudioFiles(
    Iterable<SongModel> songs, {
    required bool skipZeroDuration,
  }) {
    final audios = <AudioFile>[];
    for (final song in songs) {
      if (skipZeroDuration && (song.duration ?? 0) <= 0) continue;
      audios.add(
        AudioFile.fromSongModel(
          song,
          artworkPath: _artworkCache.pathFor(song.id),
        ),
      );
    }
    return audios;
  }

  @override
  Future<List<AudioFile>> fetchAudioFiles() async {
    await _ensurePermission();

    MediaQueryStats.querySongs++;
    final songs = await _audioQuery.querySongs(
      sortType: _sortPreferences.sortType,
      orderType: _sortPreferences.orderType,
      uriType: UriType.EXTERNAL,
    );

    final filteredSongs =
        songs
            .where(
              (song) =>
                  song.duration != 0 &&
                  !_isOpus(song) &&
                  song.album != 'Ringtones' &&
                  !_isExcluded(song.data),
            )
            .toList();

    // Store IDs for prefetchArtworks instead of running a full query again.
    final songIds = filteredSongs.map((song) => song.id).toList();
    _cachedSongIds = songIds;

    // Load cached artwork paths into memory (no synchronous file checks).
    _artworkCache.loadAllFromCache();

    final audios = _toAudioFiles(filteredSongs, skipZeroDuration: false);

    // Clean up stale artworks in the background without delaying library rendering.
    if (_firstRun) {
      _firstRun = false;
      unawaited(_artworkCache.removeMissing(songIds));
    }

    return audios;
  }

  /// Fetches missing artworks in the background (called after the UI is shown).
  @override
  Future<void> prefetchArtworks() async {
    var songIds = _cachedSongIds;

    if (songIds == null) {
      await _ensurePermission();
      MediaQueryStats.querySongs++;
      final songs = await _audioQuery.querySongs(
        sortType: _sortPreferences.sortType,
        orderType: _sortPreferences.orderType,
        uriType: UriType.EXTERNAL,
      );
      songIds =
          songs
              .where(
                (song) =>
                    song.duration != 0 &&
                    !_isOpus(song) &&
                    song.album != 'Ringtones' &&
                    !_isExcluded(song.data),
              )
              .map((song) => song.id)
              .toList();
    }

    await _artworkCache.fetchMissingArtworks(songIds);
  }

  @override
  Future<List<ArtistModel>> fetchArtists() async {
    await _ensurePermission();

    MediaQueryStats.queryArtists++;
    final artists = await _audioQuery.queryArtists(
      sortType: ArtistSortType.ARTIST,
      orderType: OrderType.ASC_OR_SMALLER,
    );
    artists.removeWhere((artist) => artist.artist == '<unknown>');
    return artists;
  }

  /// Builds the album list from one song query instead of one query per album.
  @override
  Future<List<AlbumModel>> fetchAlbums() async {
    await _ensurePermission();

    MediaQueryStats.querySongs++;
    final songs = await _audioQuery.querySongs(
      sortType: SongSortType.ALBUM,
      orderType: OrderType.ASC_OR_SMALLER,
      uriType: UriType.EXTERNAL,
    );

    final counts = <String, int>{};
    final albumIds = <String, int>{};

    for (final song in songs) {
      final album = song.album;
      if (album == null || album.isEmpty) continue;
      if ((song.duration ?? 0) <= 0) continue;
      if (_isOpus(song) || _isExcluded(song.data)) continue;

      counts[album] = (counts[album] ?? 0) + 1;
      albumIds.putIfAbsent(album, () => song.albumId ?? 0);
    }

    final names =
        counts.keys.toList()
          ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));

    return names
        .map(
          (name) => AlbumModel({
            '_id': albumIds[name],
            'album': name,
            'numsongs': counts[name],
          }),
        )
        .toList();
  }

  @override
  Future<List<AudioFile>> fetchSongsByArtist(String artistName) async {
    await _ensurePermission();
    _artworkCache.loadAllFromCache();

    MediaQueryStats.queryAudiosFrom++;
    final songs = await _audioQuery.queryAudiosFrom(
      AudiosFromType.ARTIST,
      artistName,
      sortType: SongSortType.TITLE,
      orderType: OrderType.ASC_OR_SMALLER,
    );

    return _toAudioFiles(
      songs.where((song) => !_isOpus(song) && !_isExcluded(song.data)),
      skipZeroDuration: true,
    );
  }

  @override
  Future<List<AudioFile>> fetchSongsByAlbum(String albumName) async {
    await _ensurePermission();
    _artworkCache.loadAllFromCache();

    MediaQueryStats.queryAudiosFrom++;
    final songs = await _audioQuery.queryAudiosFrom(
      AudiosFromType.ALBUM,
      albumName,
      sortType: SongSortType.TITLE,
      orderType: OrderType.ASC_OR_SMALLER,
    );

    return _toAudioFiles(
      songs.where((song) => !_isOpus(song) && !_isExcluded(song.data)),
      skipZeroDuration: true,
    );
  }
}
