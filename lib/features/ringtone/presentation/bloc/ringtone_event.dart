import 'package:equatable/equatable.dart';

abstract class SetRingToneEvent extends Equatable {
  const SetRingToneEvent();

  @override
  List<Object?> get props => [];
}

class PlayPreview extends SetRingToneEvent {
  final String url;
  final int startMs;
  final int endMs;
  final bool loop;
  final bool fromStart;

  const PlayPreview({
    required this.url,
    required this.startMs,
    required this.endMs,
    required this.loop,
    this.fromStart = false,
  });

  @override
  List<Object?> get props => [url, startMs, endMs, loop, fromStart];
}

class PausePreview extends SetRingToneEvent {
  const PausePreview();
}

class UpdateBounds extends SetRingToneEvent {
  final String url;
  final int startMs;
  final int endMs;
  final bool loop;

  const UpdateBounds({
    required this.url,
    required this.startMs,
    required this.endMs,
    required this.loop,
  });

  @override
  List<Object?> get props => [url, startMs, endMs, loop];
}

class PositionTick extends SetRingToneEvent {
  final Duration position;

  const PositionTick(this.position);

  @override
  List<Object?> get props => [position];
}

class PreviewCompleted extends SetRingToneEvent {
  const PreviewCompleted();
}
