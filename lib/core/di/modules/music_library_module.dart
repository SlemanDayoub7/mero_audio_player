import 'package:get_it/get_it.dart';

import 'package:mero_audio_player/core/preferences/sort_preferences.dart';
import 'package:mero_audio_player/features/music_library/data/repositories/audio_repository_impl.dart';
import 'package:mero_audio_player/features/music_library/domain/repositories/audio_repository.dart';
import 'package:mero_audio_player/features/music_library/domain/usecases/album_list_usecases/fetch_albums.dart';
import 'package:mero_audio_player/features/music_library/domain/usecases/album_list_usecases/fetch_songs_by_album.dart';
import 'package:mero_audio_player/features/music_library/domain/usecases/album_list_usecases/search_albums.dart';
import 'package:mero_audio_player/features/music_library/domain/usecases/artist_list_usecases/fetch_artists.dart';
import 'package:mero_audio_player/features/music_library/domain/usecases/artist_list_usecases/fetch_songs_by_artist.dart';
import 'package:mero_audio_player/features/music_library/domain/usecases/artist_list_usecases/search_artists.dart';
import 'package:mero_audio_player/features/music_library/domain/usecases/audio_list_usecases/get_audio_files.dart';
import 'package:mero_audio_player/features/music_library/domain/usecases/audio_list_usecases/search_audio_files.dart';
import 'package:mero_audio_player/features/music_library/domain/usecases/audio_list_usecases/sort_audio_files.dart';

void registerMusicLibraryModule(GetIt sl) {
  sl.registerLazySingleton<AudioRepository>(
    () => AudioRepositoryImpl(sortPreferences: sl<SortPreferences>()),
  );

  sl.registerLazySingleton(() => GetAudioFiles(sl()));
  sl.registerLazySingleton(() => SortAudioFiles());
  sl.registerLazySingleton(() => SearchAudioFiles(sl()));
  sl.registerLazySingleton(() => FetchAlbums(sl()));
  sl.registerLazySingleton(() => FetchSongsByAlbum(sl()));
  sl.registerLazySingleton(() => SearchAlbums());
  sl.registerLazySingleton(() => FetchArtists(sl()));
  sl.registerLazySingleton(() => FetchSongsByArtist(sl()));
  sl.registerLazySingleton(() => SearchArtists());
}
