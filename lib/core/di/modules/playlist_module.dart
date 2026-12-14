import 'package:get_it/get_it.dart';

import 'package:mero_audio_player/features/playlist/data/repositories/playlist_repository_impl.dart';
import 'package:mero_audio_player/features/playlist/domain/repositories/playlists_repository.dart';
import 'package:mero_audio_player/features/playlist/domain/usecases/build_smart_playlists.dart';

void registerPlaylistModule(GetIt sl) {
  sl.registerLazySingleton<PlaylistRepository>(() => PlaylistRepositoryImpl());
  sl.registerLazySingleton(() => BuildSmartPlaylists());
}
