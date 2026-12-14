import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:mero_audio_player/core/background/background_cubit.dart';
import 'package:mero_audio_player/core/background/background_settings.dart';
import 'package:mero_audio_player/core/themes/app_gradients.dart';

class AppGradientBackground extends StatelessWidget {
  final bool isForPlayer;

  const AppGradientBackground({super.key, this.isForPlayer = false});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<BackgroundCubit, BackgroundSettings>(
      builder: (context, settings) {
        return Container(
          decoration: BoxDecoration(
            gradient:
                isForPlayer
                    ? AppGradients.player(settings.color)
                    : AppGradients.background(settings.color),
          ),
        );
      },
    );
  }
}
