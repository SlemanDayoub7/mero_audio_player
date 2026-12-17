import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:just_audio/just_audio.dart';
import 'package:lottie/lottie.dart';
import 'package:mero_audio_player/core/background/background_cubit.dart';
import 'package:mero_audio_player/core/performance/device_performance.dart';
import 'package:mero_audio_player/features/music_library/domain/entities/audio_file/audio_file.dart';
import 'package:mero_audio_player/features/audio_player/presentation/widgets/audio_art_work_widget.dart';

class ArtworkPlayerWidget extends StatelessWidget {
  const ArtworkPlayerWidget({
    super.key,
    required this.player,
    required this.current,
  });

  final AudioPlayer player;
  final AudioFile current;

  @override
  Widget build(BuildContext context) {
    final lottiePath = context.watch<BackgroundCubit>().state.lottiePath;
    final reduceMotion = DevicePerformance.reducedMotion;
    return Center(
      child: SizedBox(
        width: 1.sw,
        height: 1.sw,
        child: Stack(
          alignment: Alignment.center,
          children: [
            if (!reduceMotion)
              StreamBuilder<bool>(
                stream: player.playingStream,
                initialData: player.playing,
                builder: (context, snapshot) {
                  final isPlaying = snapshot.data ?? false;
                  return Lottie.asset(
                    lottiePath,
                    animate: isPlaying,
                    frameRate: const FrameRate(DevicePerformance.lottieFps),
                    height: 1.sw,
                    width: 1.sw,
                    fit: BoxFit.contain,
                    filterQuality: FilterQuality.low,
                    addRepaintBoundary: true,
                    errorBuilder:
                        (context, error, stackTrace) => const SizedBox.shrink(),
                  );
                },
              ),
            AudioArtworkWidget(
              audio: current,
              size: 150.r,
              showIconNullWidget: true,
              borderRadius: 100.r,
            ),
          ],
        ),
      ),
    );
  }
}
