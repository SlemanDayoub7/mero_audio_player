import 'package:hive/hive.dart';

import 'package:mero_audio_player/app/app_startup_data.dart';
import 'package:mero_audio_player/core/constants/hive_boxes.dart';
import 'package:mero_audio_player/core/services/audio_handler.dart';
import 'package:mero_audio_player/features/audio_player/domain/entities/recently_played/recently_played_event.dart';
import 'package:mero_audio_player/features/music_library/domain/repositories/audio_repository.dart';
import 'package:mero_audio_player/features/playlist/domain/repositories/playlists_repository.dart';
import 'package:mero_audio_player/features/playlist/domain/usecases/build_smart_playlists.dart';

/// Restores the saved queue and builds the startup snapshot.
class PlaybackRestoreService {
  PlaybackRestoreService({
    required this.audioHandler,
    required this.audioRepository,
    required this.playlistRepository,
    required this.buildSmartPlaylists,
  });

  final AudioPlayerHandler audioHandler;
  final AudioRepository audioRepository;
  final PlaylistRepository playlistRepository;
  final BuildSmartPlaylists buildSmartPlaylists;

  Future<AppStartupData> restore() async {
    final library = await audioRepository.fetchAudioFiles();

    final session = await audioHandler.restoreSession();
    if (session != null && session.audios.isNotEmpty) {
      final index = session.index.clamp(0, session.audios.length - 1);
      await audioHandler.setPlaylist(
        session.audios,
        autoRun: false,
        initIndex: index,
      );
      if (session.position > Duration.zero) {
        await audioHandler.seek(session.position);
      }
      return AppStartupData(
        library: library,
        initialQueue: session.audios,
        initialIndex: index,
      );
    }

    var queue = library;
    int? index;

    try {
      final box = await Hive.openBox(HiveBoxes.recentlyPlayed);
      final map = box.get(HiveBoxes.lastPlayed)?.cast<String, dynamic>();
      if (map != null) {
        final last = RecentlyPlayedAudio.fromMap(map);

        switch (last.source) {
          case PlaySource.artist:
            queue = await audioRepository.fetchSongsByArtist(last.artist);
            break;
          case PlaySource.audioList:
            queue = library;
            break;
          case PlaySource.playlist:
            final playlists = await playlistRepository.getAllPlaylists();
            queue =
                playlists.lastWhere((e) => e.name == last.playListName).audios;
            break;
          case PlaySource.album:
            queue = await audioRepository.fetchSongsByAlbum(last.album);
            break;
          case PlaySource.smart:
            final smartPlaylists = buildSmartPlaylists(library);
            for (final smartPlaylist in smartPlaylists) {
              if (smartPlaylist.name == last.playListName) {
                queue = smartPlaylist.audios;
                break;
              }
            }
            if (queue.isEmpty) queue = library;
            break;
        }

        index = queue.indexWhere((e) => e.id.toString() == last.id);
        if (queue.isNotEmpty && index != -1) {
          await audioHandler.setPlaylist(
            queue,
            autoRun: false,
            initIndex: index,
          );
        }
      } else if (library.isNotEmpty) {
        await audioHandler.setPlaylist(library, autoRun: false, initIndex: 0);
      }
    } catch (_) {
      queue = library;
      if (library.isNotEmpty) {
        await audioHandler.setPlaylist(library, autoRun: false, initIndex: 0);
      }
    }

    return AppStartupData(
      library: library,
      initialQueue: queue,
      initialIndex: index,
    );
  }
}
