import 'dart:async';

import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:mero_audio_player/core/performance/device_performance.dart';

class RotatingWhilePlayingWidget extends StatefulWidget {
  final Widget child;
  final AudioPlayer player;
  final Duration duration;

  const RotatingWhilePlayingWidget({
    super.key,
    required this.child,
    required this.player,
    this.duration = const Duration(seconds: 5),
  });

  @override
  _RotatingWhilePlayingWidgetState createState() =>
      _RotatingWhilePlayingWidgetState();
}

class _RotatingWhilePlayingWidgetState extends State<RotatingWhilePlayingWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final bool _enabled;
  StreamSubscription<bool>? _playingSubscription;

  @override
  void initState() {
    super.initState();

    _enabled = !DevicePerformance.reducedMotion;
    _controller = AnimationController(vsync: this, duration: widget.duration);

    if (_enabled) {
      _playingSubscription = widget.player.playingStream.listen(_syncRotation);
      _syncRotation(widget.player.playing);
    }
  }

  void _syncRotation(bool isPlaying) {
    if (!mounted) return;
    if (isPlaying) {
      if (!_controller.isAnimating) _controller.repeat();
    } else {
      _controller.stop();
      _controller.reset();
    }
  }

  @override
  void dispose() {
    _playingSubscription?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_enabled) return widget.child;
    return RepaintBoundary(
      child: RotationTransition(turns: _controller, child: widget.child),
    );
  }
}
