import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:mero_audio_player/features/ringtone/presentation/bloc/ringtone_event.dart';
import 'package:mero_audio_player/features/ringtone/presentation/bloc/ringtone_state.dart';

class SetRingToneBloc extends Bloc<SetRingToneEvent, SetRingToneState> {
  final AudioPlayer player = AudioPlayer();

  StreamSubscription<Duration>? _positionSub;
  StreamSubscription<void>? _completeSub;

  String? _loadedUrl;
  int _startMs = 0;
  int _endMs = 0;
  bool _loop = false;
  bool _handlingBoundary = false;
  int _boundaryCooldownUntilMs = 0;

  SetRingToneBloc() : super(const SetRingTonePaused()) {
    on<PlayPreview>(_onPlayPreview);
    on<PausePreview>(_onPausePreview);
    on<UpdateBounds>(_onUpdateBounds);
    on<PositionTick>(_onPositionTick);
    on<PreviewCompleted>(_onPreviewCompleted);

    _positionSub = player.onPositionChanged.listen((position) {
      if (!isClosed) add(PositionTick(position));
    });
    _completeSub = player.onPlayerComplete.listen((_) {
      if (!isClosed) add(const PreviewCompleted());
    });
  }

  Future<SetRingToneState> _restartAfterBoundary({required bool loop}) async {
    final startPosition = Duration(milliseconds: _startMs);
    try {
      await player.pause();
      await player.seek(startPosition);
      if (loop) {
        await player.resume();
        _boundaryCooldownUntilMs = DateTime.now().millisecondsSinceEpoch + 250;
        return SetRingTonePlaying(position: startPosition);
      }
      return SetRingTonePaused(position: startPosition);
    } catch (_) {
      return SetRingTonePaused(position: startPosition);
    }
  }

  Future<void> _onPlayPreview(
    PlayPreview event,
    Emitter<SetRingToneState> emit,
  ) async {
    _startMs = event.startMs;
    _endMs = event.endMs;
    _loop = event.loop;
    final startPosition = Duration(milliseconds: _startMs);
    var resumedPosition = startPosition;

    try {
      if (_loadedUrl != event.url) {
        await player.setSourceDeviceFile(event.url);
        _loadedUrl = event.url;
        await player.seek(startPosition);
      } else if (event.fromStart) {
        await player.pause();
        await player.seek(startPosition);
      } else {
        final currentMs = state.position.inMilliseconds;
        if (currentMs < _startMs || currentMs >= _endMs) {
          await player.seek(startPosition);
        } else {
          resumedPosition = Duration(milliseconds: currentMs);
        }
      }
      await player.resume();
      _boundaryCooldownUntilMs = DateTime.now().millisecondsSinceEpoch + 150;
      emit(SetRingTonePlaying(position: resumedPosition));
    } catch (_) {
      _loadedUrl = null;
      emit(SetRingTonePaused(position: startPosition));
    }
  }

  Future<void> _onPausePreview(
    PausePreview event,
    Emitter<SetRingToneState> emit,
  ) async {
    try {
      if (_loadedUrl != null) {
        await player.pause();
      }
    } catch (_) {}
    emit(SetRingTonePaused(position: state.position));
  }

  Future<void> _onUpdateBounds(
    UpdateBounds event,
    Emitter<SetRingToneState> emit,
  ) async {
    _startMs = event.startMs;
    _endMs = event.endMs;
    _loop = event.loop;
    final playing = state is SetRingTonePlaying;
    final currentMs = state.position.inMilliseconds;
    final outsideBounds = currentMs < _startMs || currentMs >= _endMs;
    if (!outsideBounds) return;

    final startPosition = Duration(milliseconds: _startMs);
    if (_loadedUrl != null && _loadedUrl == event.url) {
      try {
        await player.seek(startPosition);
      } catch (_) {}
    }
    emit(
      playing
          ? SetRingTonePlaying(position: startPosition)
          : SetRingTonePaused(position: startPosition),
    );
  }

  Future<void> _onPositionTick(
    PositionTick event,
    Emitter<SetRingToneState> emit,
  ) async {
    final position = event.position;
    final positionMs = position.inMilliseconds;

    if (state is SetRingTonePlaying && _endMs > _startMs) {
      if (positionMs >= _endMs) {
        if (_handlingBoundary) return;
        if (DateTime.now().millisecondsSinceEpoch < _boundaryCooldownUntilMs) {
          return;
        }
        _handlingBoundary = true;
        try {
          final nextState = await _restartAfterBoundary(loop: _loop);
          emit(nextState);
        } finally {
          _handlingBoundary = false;
        }
        return;
      }
      final clampedMs = positionMs.clamp(_startMs, _endMs);
      emit(SetRingTonePlaying(position: Duration(milliseconds: clampedMs)));
    } else if (state is SetRingTonePaused) {
      emit(SetRingTonePaused(position: position));
    }
  }

  Future<void> _onPreviewCompleted(
    PreviewCompleted event,
    Emitter<SetRingToneState> emit,
  ) async {
    if (state is! SetRingTonePlaying || _handlingBoundary) return;
    if (_endMs <= _startMs) return;
    _handlingBoundary = true;
    try {
      final nextState = await _restartAfterBoundary(loop: _loop);
      emit(nextState);
    } finally {
      _handlingBoundary = false;
    }
  }

  @override
  Future<void> close() async {
    await _positionSub?.cancel();
    await _completeSub?.cancel();
    try {
      await player.stop();
    } catch (_) {}
    try {
      await player.dispose();
    } catch (_) {}
    return super.close();
  }
}
