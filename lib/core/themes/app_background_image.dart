import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:mero_audio_player/core/background/background_cubit.dart';
import 'package:mero_audio_player/core/background/background_settings.dart';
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

        return Stack(
          fit: StackFit.expand,
          children: [
            if (isAsset)
              Image.asset(
                path,
                fit: BoxFit.cover,
                errorBuilder:
                    (context, error, stackTrace) => const SizedBox.shrink(),
              )
            else
              Image.file(
                File(path),
                fit: BoxFit.cover,
                errorBuilder:
                    (context, error, stackTrace) => const SizedBox.shrink(),
              ),
            AppGradientBackground(isForPlayer: isForPlayer),
            Container(color: Colors.black.withOpacity(0.1)),
          ],
        );
      },
    );
  }
}
