import 'package:bloc/bloc.dart';
import 'package:equalizer_flutter/equalizer_flutter.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';
import 'package:just_audio/just_audio.dart';

import 'package:mero_audio_player/core/constants/hive_boxes.dart';
import 'package:mero_audio_player/features/audio_player/domain/entities/recently_played/recently_played_event.dart';
import 'package:mero_audio_player/features/music_library/domain/repositories/audio_repository.dart';
import 'package:mero_audio_player/features/playlist/domain/repositories/playlists_repository.dart';
import 'package:mero_audio_player/features/playlist/domain/usecases/build_smart_playlists.dart';
import 'package:mero_audio_player/core/services/audio_handler.dart';
import '../../../../music_library/domain/entities/audio_file/audio_file.dart';
part 'audio_player_event.dart';
part 'audio_player_state.dart';

class AudioPlayerBloc extends Bloc<AudioPlayerEvent, AudioPlayerState> {
  final AudioPlayerHandler playerHandler;
  final AudioRepository audioRepository;
  final PlaylistRepository playlistRepository;
  static const _boxName = HiveBoxes.recentlyPlayed;
  late Box _box;
  late Box _playCountsBox;
  List<AudioFile> currentPlaylist;
  int? currentIndex;
  PlaybackMode _playbackMode = PlaybackMode.repeatAll;
  PlaySource _playSource = PlaySource.audioList;
  String _playlistName = '';
  // Equalizer state
  AudioPlayerBloc({
    required this.playerHandler,
    required this.playlistRepository,
    required this.audioRepository,
    List<AudioFile>? initialPlaylist,
    int? initialIndex,
  }) : currentPlaylist = initialPlaylist ?? [],
       currentIndex = initialIndex,
       super(const AudioPlayerInitial()) {
    _initHive();
    // Listen for track changes
    playerHandler.player.setLoopMode(LoopMode.all);
    playerHandler.player.currentIndexStream.listen((index) {
      currentIndex = index;
      if (index != null && playerHandler.queue.value.isNotEmpty) {
        final mediaItem = playerHandler.queue.value[index];
        final audio = AudioFile(
          id: int.parse(mediaItem.id),
          title: mediaItem.title,
          artist: mediaItem.artist,
          album: mediaItem.album,
          uri: mediaItem.extras?['uri'],
          duration: mediaItem.duration?.inMilliseconds,
        );
        add(_InternalAudioChanged(audio));
      }
    });
    on<PlayAudioRange>((event, emit) async {
      // Set playlist if changed
    });
    on<SetPlaybackSpeed>((event, emit) async {
      await playerHandler.player.setSpeed(event.speed);
      // Return the current state after the change if needed.
      emit(_mapToState(current: state.current));
    });
    // Play audio
    on<PlayAudio>((event, emit) async {
      if (event.audios != currentPlaylist) {
        await playerHandler.setPlaylist(event.audios, autoRun: false);
        currentPlaylist = event.audios;
      }
      if (event.runAutomatically!) {
        await playerHandler.playAudio(event.audio);
      }

      _playSource = event.source;
      _playlistName = event.playlistName ?? '';
      emit(_mapToState(current: event.audio));
    });

    // Pause
    on<PauseAudio>((event, emit) async {
      await playerHandler.pause();
      emit(_mapToState(current: state.current));
    });

    // Resume
    on<ResumeAudio>((event, emit) async {
      await playerHandler.play();
      emit(_mapToState(current: state.current));
    });

    // Stop
    on<StopAudio>((event, emit) async {
      await playerHandler.stop();
      emit(_mapToState(current: state.current));
    });

    // Seek
    on<SeekAudio>((event, emit) async {
      await playerHandler.seek(event.position);
    });

    // Next
    on<NextAudio>((event, emit) async {
      await playerHandler.skipToNext();
      _emitCurrentFromPlayer(emit);
    });

    // Previous
    on<PreviousAudio>((event, emit) async {
      await playerHandler.skipToPrevious();
      _emitCurrentFromPlayer(emit);
    });

    // Internal track change
    on<_InternalAudioChanged>((event, emit) {
      _incrementPlayCount(event.audio.id);
      emit(_mapToState(current: event.audio));
    });

    // Remove an audio from the current queue
    on<RemoveFromQueue>((event, emit) async {
      final idx = currentPlaylist.indexWhere((a) => a.id == event.audio.id);
      if (idx == -1) return;
      final wasCurrent = idx == (currentIndex ?? -1);
      final newPlaylist = List<AudioFile>.from(currentPlaylist)..removeAt(idx);

      if (newPlaylist.isEmpty) {
        await playerHandler.stop();
        currentPlaylist = [];
        emit(_mapToState(current: state.current));
        return;
      }

      final currentPos = playerHandler.player.position;
      final playing = playerHandler.player.playing;

      final wasLast =
          currentIndex != null && currentIndex == currentPlaylist.length - 1;
      final newInitIndex =
          currentIndex == null
              ? 0
              : wasLast
              ? newPlaylist.length - 1
              : (currentIndex! < idx ? currentIndex! : currentIndex! - 1);

      await playerHandler.setPlaylist(
        newPlaylist,
        autoRun: false,
        initIndex: newInitIndex,
      );

      if (wasCurrent || currentIndex == null) {
        if (playing) {
          await playerHandler.seek(currentPos);
          await playerHandler.play();
        }
      }

      currentPlaylist = newPlaylist;
      final newCurrent =
          newInitIndex < newPlaylist.length
              ? newPlaylist[newInitIndex]
              : state.current;
      emit(_mapToState(current: newCurrent));
    });

    on<TogglePlaybackMode>((event, emit) async {
      _playbackMode = event.playbackMode;
      switch (event.playbackMode) {
        case PlaybackMode.repeatAll:
          await playerHandler.player.setShuffleModeEnabled(false);
          await playerHandler.player.setLoopMode(LoopMode.all);
          break;
        case PlaybackMode.repeatOne:
          await playerHandler.player.setShuffleModeEnabled(false);
          await playerHandler.player.setLoopMode(LoopMode.one);
          break;
        case PlaybackMode.shuffle:
          await playerHandler.player.setShuffleModeEnabled(true);
          await playerHandler.player.setLoopMode(LoopMode.off);

          break;
      }

      emit(_mapToState(current: state.current));
    });
  }
  // Toggle repeat

  /// Build state with current shuffle & repeat values
  AudioPlayerState _mapToState({required AudioFile? current}) {
    final player = playerHandler.player;
    final speed = player.speed;

    if (current == null) {
      return AudioPlayerPaused(
        current: null,
        playSource: _playSource,
        playbackMode: _playbackMode,
        playlistName: _playlistName,
        speed: speed,
      );
    }

    final RecentlyPlayedAudio recentlyPlayedAudio = RecentlyPlayedAudio(
      id: current.id.toString(),
      playListName: _playlistName,
      album: current.album ?? '',
      artist: current.artist ?? '',
      source: _playSource,
    );
    try {
      _box.put(HiveBoxes.lastPlayed, recentlyPlayedAudio.toMap());
    } catch (e) {
      debugPrint('Failed to save last played audio: $e');
    }
    return player.playing
        ? AudioPlayerPlaying(
          playSource: _playSource,
          current: current,
          playbackMode: _playbackMode,
          playlistName: _playlistName,
          speed: speed,
        )
        : AudioPlayerPaused(
          current: current,
          playSource: _playSource,
          playbackMode: _playbackMode,
          playlistName: _playlistName,
          speed: speed,
        );
  }

  Future<void> _initHive() async {
    if (!Hive.isBoxOpen(_boxName)) {
      _box = await Hive.openBox(_boxName);
    } else {
      _box = Hive.box(_boxName);
    }
    if (!Hive.isBoxOpen(HiveBoxes.playCounts)) {
      _playCountsBox = await Hive.openBox(HiveBoxes.playCounts);
    } else {
      _playCountsBox = Hive.box(HiveBoxes.playCounts);
    }
  }

  void _incrementPlayCount(int id) {
    try {
      final current = _playCountsBox.get(id);
      _playCountsBox.put(id, (current ?? 0) + 1);
      BuildSmartPlaylists.invalidateCache();
    } catch (_) {}
  }

  void _emitCurrentFromPlayer(Emitter<AudioPlayerState> emit) async {
    final index = playerHandler.player.currentIndex;
    if (index != null && playerHandler.queue.value.isNotEmpty) {
      final mediaItem = playerHandler.queue.value[index];
      final audio = AudioFile(
        id: int.parse(mediaItem.id),
        title: mediaItem.title,
        artist: mediaItem.artist,
        album: mediaItem.album,
        uri: mediaItem.extras?['uri'],
        duration: mediaItem.duration?.inMilliseconds,
      );

      emit(_mapToState(current: audio));
    }
  }

  @override
  Future<void> close() {
    EqualizerFlutter.release();
    EqualizerFlutter.setEnabled(false);
    EqualizerFlutter.removeAudioSessionId(0);

    return super.close();
  }
}
