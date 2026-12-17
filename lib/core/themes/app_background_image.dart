import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:mero_audio_player/core/background/background_cubit.dart';
import 'package:mero_audio_player/core/background/background_settings.dart';
import 'package:mero_audio_player/core/performance/device_performance.dart';
import 'package:mero_audio_player/core/widgets/app_gradient_background.dart';

class AppBackgroundImage extends StatelessWidget {
  final bool isForPlayer;

  const AppBackgroundImage({super.key, this.isForPlayer = false});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<BackgroundCubit, BackgroundSettings>(
      builder: (context, settings) {
        final path = settings.imagePath;
        final isAsset = path.contains('assets');
        final screenWidth = MediaQuery.sizeOf(context).width;
        final devicePixelRatio = MediaQuery.devicePixelRatioOf(context);
        final cacheWidth =
            (screenWidth *
                    devicePixelRatio *
                    (DevicePerformance.reducedMotion ? 0.75 : 1.0))
                .round();

        return RepaintBoundary(
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (isAsset)
                Image.asset(
                  path,
                  fit: BoxFit.cover,
                  cacheWidth: cacheWidth,
                  filterQuality: FilterQuality.low,
                  errorBuilder:
                      (context, error, stackTrace) => const SizedBox.shrink(),
                )
              else
                Image.file(
                  File(path),
                  fit: BoxFit.cover,
                  cacheWidth: cacheWidth,
                  filterQuality: FilterQuality.low,
                  errorBuilder:
                      (context, error, stackTrace) => const SizedBox.shrink(),
                ),
              AppGradientBackground(isForPlayer: isForPlayer),
              Container(color: Colors.black.withOpacity(0.1)),
            ],
          ),
        );
      },
    );
  }
}
