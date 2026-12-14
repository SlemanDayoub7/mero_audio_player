import 'package:mero_audio_player/core/services/artwork_cache_service.dart';
import 'package:mero_audio_player/core/di/injection.dart';
import 'package:on_audio_query/on_audio_query.dart';
import '../../domain/entities/audio_file/audio_file.dart';
import '../../domain/repositories/audio_repository.dart';

bool firstRun = true;
String placeArtwork = '';

class AudioRepositoryImpl implements AudioRepository {
  final OnAudioQuery _audioQuery = OnAudioQuery();
  final ArtworkCacheService _artworkCache = ArtworkCacheService.instance;

  // Folders you want to exclude (no trailing slash, lower-case for consistency)
  final List<String> _excludedFolders = [];

  // Helper to check if path belongs to excluded folder
  bool _isExcluded(String? path) {
    if (path == null) return false;
    final lowerPath = path.toLowerCase();
    return _excludedFolders.any((excluded) => lowerPath.contains(excluded));
  }

  @override
  Future<List<AudioFile>> fetchAudioFiles() async {
    bool perm = await _audioQuery.permissionsStatus();
    if (!perm) {
      perm = await _audioQuery.permissionsRequest();
      if (!perm) throw Exception('Permission denied');
    }

    var songs = await _audioQuery.querySongs(
      sortType: selectedSort,
      orderType: orderType,
      uriType: UriType.EXTERNAL,
    );

    final filteredSongs =
        songs
            .where(
              (song) =>
                  song.duration != 0 &&
                  song.fileExtension != 'opus' &&
                  song.album != 'Ringtones' &&
                  !_isExcluded(song.data),
            )
            .toList();

    // تحميل مسارات الأغلفة المخزّنة في الذاكرة (سريع جداً، دفعة واحدة).
    _artworkCache.loadAllFromCache();

    // بناء القائمة فوراً مع مسارات الأغلفة من الكاش (لكل الجلسات).
    final audios = filteredSongs
        .map(
          (song) => AudioFile.fromSongModel(
            song,
            artworkPath: _artworkCache.pathFor(song.id),
          ),
        )
        .toList();

    // تنظيف مسارات الأغلفة لأغانٍ لم تعد موجودة.
    if (firstRun) {
      await _artworkCache.removeMissing(filteredSongs.map((s) => s.id).toList());
    }
    firstRun = false;

    return audios;
  }

  /// يجلب الأغلفة الناقصة في الخلفية (يُستدعى بعد عرض التطبيق).
  @override
  Future<void> prefetchArtworks() async {
    final songIds = (await _audioQuery.querySongs())
        .where((s) => s.duration != 0)
        .map((s) => s.id)
        .toList();
    await _artworkCache.fetchMissingArtworks(songIds);
  }

  @override
  Future<List<ArtistModel>> fetchArtists() async {
    bool perm = await _audioQuery.permissionsStatus();
    if (!perm) {
      perm = await _audioQuery.permissionsRequest();
      if (!perm) throw Exception('Permission denied');
    }

    List<ArtistModel> artists = await _audioQuery.queryArtists(
      sortType: ArtistSortType.ARTIST,
      orderType: OrderType.ASC_OR_SMALLER,
    );
    artists.removeWhere((artist) => artist.artist == "<unknown>");
    return artists;
  }

  @override
  Future<List<AlbumModel>> fetchAlbums() async {
    final albums = await _audioQuery.queryAlbums(
      sortType: AlbumSortType.ALBUM,
      orderType: orderType,
    );

    List<AlbumModel> validAlbums = [];

    for (final album in albums) {
      final songs = await fetchSongsByAlbum(album.album);
      if (songs.isNotEmpty) {
        AlbumModel albumModel = AlbumModel({
          'album': album.album,
          'numsongs': songs.length,
        });
        validAlbums.add(albumModel);
      }
    }

    return validAlbums;
  }

  @override
  Future<List<AudioFile>> fetchSongsByArtist(String artistName) async {
    _artworkCache.loadAllFromCache();
    bool perm = await _audioQuery.permissionsStatus();
    if (!perm) {
      perm = await _audioQuery.permissionsRequest();
      if (!perm) throw Exception('Permission denied');
    }

    var songs = await _audioQuery.queryAudiosFrom(
      AudiosFromType.ARTIST,
      artistName,
      sortType: SongSortType.TITLE,
      orderType: OrderType.ASC_OR_SMALLER,
    );

    final filteredSongs =
        songs
            .where(
              (song) => song.fileExtension != 'opus' && !_isExcluded(song.data),
            )
            .toList();

    final List<AudioFile> audioFiles = [];

    for (final song in filteredSongs) {
      if ((song.duration ?? 0) <= 0) {
        continue;
      }
      audioFiles.add(
        AudioFile.fromSongModel(song, artworkPath: _artworkCache.pathFor(song.id)),
      );
    }

    return audioFiles;
  }

  @override
  Future<List<AudioFile>> fetchSongsByAlbum(String albumName) async {
    _artworkCache.loadAllFromCache();
    bool perm = await _audioQuery.permissionsStatus();
    if (!perm) {
      perm = await _audioQuery.permissionsRequest();
      if (!perm) throw Exception('Permission denied');
    }

    var songs = await _audioQuery.queryAudiosFrom(
      AudiosFromType.ALBUM,
      albumName,
      sortType: SongSortType.TITLE,
      orderType: OrderType.ASC_OR_SMALLER,
    );

    final filteredSongs =
        songs
            .where(
              (song) => song.fileExtension != 'opus' && !_isExcluded(song.data),
            )
            .toList();

    final List<AudioFile> audioFiles = [];

    for (final song in filteredSongs) {
      if ((song.duration ?? 0) <= 0) {
        continue;
      }
      audioFiles.add(
        AudioFile.fromSongModel(song, artworkPath: _artworkCache.pathFor(song.id)),
      );
    }

    return audioFiles;
  }
}
