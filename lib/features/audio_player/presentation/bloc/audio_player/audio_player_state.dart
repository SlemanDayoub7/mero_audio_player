part of 'audio_player_bloc.dart';

abstract class AudioPlayerState extends Equatable {
  final AudioFile? current;
  final PlaybackMode playbackMode;
  final double speed;
  final PlaySource playSource;
  final String playlistName;
  const AudioPlayerState({
    this.playSource = PlaySource.audioList,
    this.current,
    this.playbackMode = PlaybackMode.repeatAll,
    this.speed = 1.0,
    this.playlistName = '',
  });

  bool get isPlaying => this is AudioPlayerPlaying;

  @override
  List<Object?> get props => [
    current ?? '',
    playbackMode,
    speed,
    playSource,
    playlistName,
  ];
}

class AudioPlayerInitial extends AudioPlayerState {
  const AudioPlayerInitial() : super(current: null);
}

class AudioPlayerPlaying extends AudioPlayerState {
  const AudioPlayerPlaying({
    AudioFile? current,
    required PlaybackMode playbackMode,
    required PlaySource playSource,
    String playlistName = '',
    double speed = 1.0,
  }) : super(
         current: current,
         playbackMode: playbackMode,
         speed: speed,
         playSource: playSource,
         playlistName: playlistName,
       );
}

class AudioPlayerPaused extends AudioPlayerState {
  const AudioPlayerPaused({
    AudioFile? current,
    required PlaybackMode playbackMode,
    required PlaySource playSource,
    String playlistName = '',
    double speed = 1.0,
  }) : super(
         current: current,
         playbackMode: playbackMode,
         speed: speed,
         playSource: playSource,
         playlistName: playlistName,
       );
}
