import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:mero_audio_player/app/app_startup_data.dart';
import 'package:mero_audio_player/core/background/background_cubit.dart';
import 'package:mero_audio_player/core/di/injection.dart';
import 'package:mero_audio_player/core/localization/locale_cubit.dart';
import 'package:mero_audio_player/core/services/audio_handler.dart';
import 'package:mero_audio_player/features/audio_player/presentation/bloc/audio_player/audio_player_bloc.dart';
import 'package:mero_audio_player/features/music_library/presentation/bloc/album_list/album_list_bloc.dart';
import 'package:mero_audio_player/features/music_library/presentation/bloc/artist_list/artist_list_bloc.dart';
import 'package:mero_audio_player/features/music_library/presentation/bloc/audio_list/audio_list_bloc.dart';
import 'package:mero_audio_player/features/music_library/domain/usecases/album_list_usecases/fetch_albums.dart';
import 'package:mero_audio_player/features/music_library/domain/usecases/album_list_usecases/fetch_songs_by_album.dart';
import 'package:mero_audio_player/features/music_library/domain/usecases/album_list_usecases/search_albums.dart';
import 'package:mero_audio_player/features/music_library/domain/usecases/artist_list_usecases/fetch_artists.dart';
import 'package:mero_audio_player/features/music_library/domain/usecases/artist_list_usecases/fetch_songs_by_artist.dart';
import 'package:mero_audio_player/features/music_library/domain/usecases/artist_list_usecases/search_artists.dart';
import 'package:mero_audio_player/features/music_library/domain/usecases/audio_list_usecases/get_audio_files.dart';
import 'package:mero_audio_player/features/music_library/domain/usecases/audio_list_usecases/search_audio_files.dart';
import 'package:mero_audio_player/features/music_library/domain/usecases/audio_list_usecases/sort_audio_files.dart';
import 'package:mero_audio_player/features/playlist/presentation/bloc/playlist_bloc.dart';

List<BlocProvider> getProviders(BuildContext context) => [
  BlocProvider<LocaleCubit>(
    create: (_) => LocaleCubit(context.savedLocale ?? context.locale),
  ),
  BlocProvider<BackgroundCubit>.value(value: sl<BackgroundCubit>()),
  BlocProvider<AudioListBloc>(
    create:
        (_) => AudioListBloc(
          repository: sl(),
          getAudioFiles: sl<GetAudioFiles>(),
          sortAudioFiles: sl<SortAudioFiles>(),
          searchAudioFiles: sl<SearchAudioFiles>(),
        )..add(LoadAudioList(sl<AppStartupData>().library)),
  ),
  BlocProvider<AudioPlayerBloc>(
    create: (_) {
      final startup = sl<AppStartupData>();
      return AudioPlayerBloc(
        playerHandler: sl<AudioPlayerHandler>(),
        playlistRepository: sl(),
        audioRepository: sl(),
        initialPlaylist: startup.initialQueue,
        initialIndex: startup.initialIndex,
      );
    },
  ),
  BlocProvider<PlaylistBloc>(
    create: (_) => PlaylistBloc(repository: sl())..add(LoadPlaylists()),
  ),
  BlocProvider<ArtistListBloc>(
    create:
        (_) => ArtistListBloc(
          searchArtists: sl<SearchArtists>(),
          fetchArtists: sl<FetchArtists>(),
          fetchSongsByArtist: sl<FetchSongsByArtist>(),
        ),
  ),
  BlocProvider<AlbumListBloc>(
    create:
        (_) => AlbumListBloc(
          searchAlbums: sl<SearchAlbums>(),
          fetchAlbums: sl<FetchAlbums>(),
          fetchSongsByAlbum: sl<FetchSongsByAlbum>(),
        ),
  ),
];
