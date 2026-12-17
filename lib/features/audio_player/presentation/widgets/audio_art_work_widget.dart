import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:mero_audio_player/core/services/artwork_cache_service.dart';
import 'package:mero_audio_player/gen/assets.gen.dart';
import '../../../music_library/domain/entities/audio_file/audio_file.dart';

class AudioArtworkWidget extends StatefulWidget {
  final AudioFile audio;
  final double size;
  final double borderRadius;
  final bool? showNullWidget;
  final bool? showIconNullWidget;
  final Color? backgroundColor;
  const AudioArtworkWidget({
    super.key,
    required this.audio,
    this.size = 60,
    this.borderRadius = 35,
    this.backgroundColor,
    this.showNullWidget = true,
    this.showIconNullWidget = false,
  });

  @override
  State<AudioArtworkWidget> createState() => _AudioArtworkWidgetState();
}

class _AudioArtworkWidgetState extends State<AudioArtworkWidget> {
  final ArtworkCacheService _cache = ArtworkCacheService.instance;
  StreamSubscription<void>? _refreshSubscription;
  late String? _path;

  @override
  void initState() {
    super.initState();
    _path = _cache.pathFor(widget.audio.id);
    _subscribe();
  }

  @override
  void didUpdateWidget(AudioArtworkWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.audio.id != widget.audio.id) {
      _path = _cache.pathFor(widget.audio.id);
    }
  }

  void _subscribe() {
    _refreshSubscription = _cache.refreshStream.listen((_) {
      if (!mounted) return;
      final newPath = _cache.pathFor(widget.audio.id);
      if (newPath != _path) {
        setState(() => _path = newPath);
      }
    });
  }

  @override
  void dispose() {
    _refreshSubscription?.cancel();
    super.dispose();
  }

  Widget _placeholder(BuildContext context) {
    final cacheSize =
        (widget.size * MediaQuery.devicePixelRatioOf(context)).round();
    final Widget fallback;
    if (widget.showIconNullWidget!) {
      fallback = Assets.icons.music.svg(
        width: widget.size,
        height: widget.size,
        color: Colors.white,
      );
    } else if (widget.showNullWidget!) {
      fallback = Assets.images.logo.image(
        width: widget.size,
        height: widget.size,
        cacheWidth: cacheSize,
        cacheHeight: cacheSize,
        filterQuality: FilterQuality.low,
      );
    } else {
      fallback = const SizedBox.shrink();
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(widget.borderRadius),
      child: fallback,
    );
  }

  @override
  Widget build(BuildContext context) {
    final cacheSize =
        (widget.size * MediaQuery.devicePixelRatioOf(context)).round();
    return Container(
      width: widget.size,
      height: widget.size,
      padding: EdgeInsets.all(3.r),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: widget.backgroundColor,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(widget.borderRadius),
        child:
            _path != null
                ? Image.file(
                  File(_path!),
                  fit: BoxFit.cover,
                  width: widget.size,
                  height: widget.size,
                  cacheWidth: cacheSize,
                  cacheHeight: cacheSize,
                  filterQuality: FilterQuality.low,
                  errorBuilder:
                      (context, error, stack) => _placeholder(context),
                )
                : _placeholder(context),
      ),
    );
  }
}
