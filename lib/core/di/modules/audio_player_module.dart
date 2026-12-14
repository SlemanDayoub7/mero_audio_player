import 'package:audio_service/audio_service.dart';
import 'package:get_it/get_it.dart';

import 'package:mero_audio_player/core/constants/app_constants.dart';
import 'package:mero_audio_player/core/services/audio_handler.dart';
import 'package:mero_audio_player/core/utils/artwork_utils.dart';
import 'package:mero_audio_player/features/audio_player/data/playback_restore_service.dart';
import 'package:mero_audio_player/features/music_library/domain/repositories/audio_repository.dart';
import 'package:mero_audio_player/features/playlist/domain/repositories/playlists_repository.dart';
import 'package:mero_audio_player/features/playlist/domain/usecases/build_smart_playlists.dart';
import 'package:mero_audio_player/gen/assets.gen.dart';

Future<void> registerAudioPlayerModule(GetIt sl) async {
  final fallbackArtworkPath =
      await ArtworkUtils.loadAssetAsFile(Assets.images.logo.path) ?? '';

  final handler = await AudioService.init(
    builder: () => AudioPlayerHandler(fallbackArtworkPath: fallbackArtworkPath),
    config: AudioServiceConfig(
      androidNotificationChannelId: AppConstants.androidNotificationChannelId,
      androidNotificationChannelName:
          AppConstants.androidNotificationChannelName,
      androidStopForegroundOnPause: AppConstants.androidStopForegroundOnPause,
    ),
  );

  sl.registerSingleton<AudioPlayerHandler>(handler);
  sl.registerLazySingleton<PlaybackRestoreService>(
    () => PlaybackRestoreService(
      audioHandler: sl<AudioPlayerHandler>(),
      audioRepository: sl<AudioRepository>(),
      playlistRepository: sl<PlaylistRepository>(),
      buildSmartPlaylists: sl<BuildSmartPlaylists>(),
    ),
  );
}
