import 'package:equatable/equatable.dart';

abstract class SetRingToneState extends Equatable {
  final Duration position;

  const SetRingToneState({this.position = Duration.zero});

  bool get isPlaying => this is SetRingTonePlaying;

  @override
  List<Object?> get props => [position];
}

class SetRingToneInitial extends SetRingToneState {
  const SetRingToneInitial() : super();
}

class SetRingTonePlaying extends SetRingToneState {
  const SetRingTonePlaying({super.position});
}

class SetRingTonePaused extends SetRingToneState {
  const SetRingTonePaused({super.position});
}
