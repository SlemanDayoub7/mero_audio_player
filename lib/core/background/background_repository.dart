import 'package:flutter/material.dart';
import 'package:hive/hive.dart';

import 'package:mero_audio_player/core/background/background_settings.dart';
import 'package:mero_audio_player/core/constants/hive_boxes.dart';

/// Reads and persists background settings in Hive.
class BackgroundRepository {
  const BackgroundRepository();

  BackgroundSettings load() {
    if (!Hive.isBoxOpen(HiveBoxes.background)) {
      return BackgroundSettings.defaults;
    }

    final box = Hive.box(HiveBoxes.background);
    final savedColor = box.get(HiveBoxes.backgroundColor);
    final savedImage = box.get(HiveBoxes.backgroundImage);
    final savedLottie = box.get(HiveBoxes.backgroundLottie);

    return BackgroundSettings(
      color:
          savedColor is int
              ? Color(savedColor)
              : BackgroundSettings.defaultColor,
      imagePath:
          savedImage is String && savedImage.isNotEmpty
              ? savedImage
              : BackgroundSettings.defaultImagePath,
      lottiePath:
          savedLottie is String && savedLottie.isNotEmpty
              ? savedLottie
              : BackgroundSettings.defaultLottiePath,
    );
  }

  Future<void> save(BackgroundSettings settings) async {
    final box = Hive.box(HiveBoxes.background);
    await Future.wait([
      box.put(HiveBoxes.backgroundColor, settings.color.value),
      box.put(HiveBoxes.backgroundImage, settings.imagePath),
      box.put(HiveBoxes.backgroundLottie, settings.lottiePath),
    ]);
  }
}
