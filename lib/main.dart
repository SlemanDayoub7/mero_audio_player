import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import 'package:mero_audio_player/app/app_bootstrap.dart';
import 'package:mero_audio_player/app/my_app.dart';
import 'package:mero_audio_player/core/constants/app_constants.dart';
import 'package:mero_audio_player/core/localization/languages.dart';

Future<void> main() async {
  final bootstrap = await AppBootstrap.initialize();

  runApp(
    EasyLocalization(
      startLocale: bootstrap.initialLocale,
      fallbackLocale: Languages.en.locale,
      path: AppConstants.assetsLocalesPath,
      supportedLocales: Languages.list.map((e) => e.locale).toList(),
      child: const MyApp(),
    ),
  );
}
