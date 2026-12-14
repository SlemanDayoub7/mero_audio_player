import 'package:equalizer_flutter/equalizer_flutter.dart';
import 'package:get_it/get_it.dart';
import 'package:hive/hive.dart';

import 'package:mero_audio_player/app/app_startup_data.dart';
import 'package:mero_audio_player/core/background/background_cubit.dart';
import 'package:mero_audio_player/core/constants/hive_boxes.dart';
import 'package:mero_audio_player/core/di/modules/audio_player_module.dart';
import 'package:mero_audio_player/core/di/modules/core_module.dart';
import 'package:mero_audio_player/core/di/modules/music_library_module.dart';
import 'package:mero_audio_player/core/di/modules/playlist_module.dart';
import 'package:mero_audio_player/features/audio_player/data/playback_restore_service.dart';
import 'package:mero_audio_player/features/music_library/domain/entities/artwork/artwork.dart';
import 'package:mero_audio_player/features/music_library/domain/entities/audio_file/audio_file.dart';
import 'package:mero_audio_player/features/music_library/domain/repositories/audio_repository.dart';
import 'package:mero_audio_player/features/playlist/domain/entities/chapter/chapter.dart';
import 'package:mero_audio_player/features/playlist/domain/entities/playlist/playlist.dart';

final sl = GetIt.instance;

class Injection {
  static Future<void> initCore() async {
    await registerCoreModule(sl);
    sl<BackgroundCubit>().load();
  }

  static Future<void> init() async {
    _initEqualizer();
    await _initHiveBoxes();
    registerMusicLibraryModule(sl);
    registerPlaylistModule(sl);
    await registerAudioPlayerModule(sl);

    final startupData = await sl<PlaybackRestoreService>().restore();
    sl.registerSingleton<AppStartupData>(startupData);

    _prefetchArtworksInBackground();
  }

  static Future<void> _initHiveBoxes() async {
    Hive.registerAdapter(ChapterAdapter());
    Hive.registerAdapter(PlaylistAdapter());
    Hive.registerAdapter(AudioFileAdapter());
    Hive.registerAdapter(ArtworkAdapter());

    await Hive.openBox<Playlist>(HiveBoxes.playlists);
    await Hive.openBox(HiveBoxes.sortType);
    await Hive.openBox(HiveBoxes.settings);
    await Hive.openBox<Artwork>(HiveBoxes.artworks);
    await Hive.openBox(HiveBoxes.playCounts);
    await Hive.openBox(HiveBoxes.session);
  }

  static void _initEqualizer() {
    EqualizerFlutter.init(0);
    EqualizerFlutter.setEnabled(false);
  }

  static void _prefetchArtworksInBackground() {
    Future<void>.delayed(
      const Duration(milliseconds: 500),
      () => sl<AudioRepository>().prefetchArtworks(),
    );
  }
}
