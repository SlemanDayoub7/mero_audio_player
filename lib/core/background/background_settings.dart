import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';

import 'package:mero_audio_player/gen/assets.gen.dart';

/// User-selected background: color, image, and player background.
class BackgroundSettings extends Equatable {
  const BackgroundSettings({
    required this.color,
    required this.imagePath,
    required this.lottiePath,
  });

  static const Color defaultColor = Color(0xFF121212);
  static String get defaultImagePath => Assets.images.mate.path;
  static String get defaultLottiePath => Assets.lottie.decentSoundwavesWhite;

  static BackgroundSettings get defaults => BackgroundSettings(
    color: defaultColor,
    imagePath: defaultImagePath,
    lottiePath: defaultLottiePath,
  );

  final Color color;
  final String imagePath;
  final String lottiePath;

  BackgroundSettings copyWith({
    Color? color,
    String? imagePath,
    String? lottiePath,
  }) {
    return BackgroundSettings(
      color: color ?? this.color,
      imagePath: imagePath ?? this.imagePath,
      lottiePath: lottiePath ?? this.lottiePath,
    );
  }

  @override
  List<Object?> get props => [color, imagePath, lottiePath];
}
