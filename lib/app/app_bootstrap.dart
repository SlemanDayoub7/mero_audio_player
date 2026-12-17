import 'dart:io';
import 'dart:ui' as ui;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:media_store_plus/media_store_plus.dart';
import 'package:mero_audio_player/core/constants/app_constants.dart';
import 'package:mero_audio_player/core/constants/hive_boxes.dart';
import 'package:mero_audio_player/core/di/injection.dart';
import 'package:mero_audio_player/core/performance/device_performance.dart';
import 'package:mero_audio_player/core/themes/app_system_ui.dart';
import 'package:permission_handler/permission_handler.dart';

class AppBootstrapResult {
  const AppBootstrapResult({required this.initialLocale});

  final Locale initialLocale;
}

class AppBootstrap {
  AppBootstrap._();

  static Future<AppBootstrapResult> initialize() async {
    WidgetsFlutterBinding.ensureInitialized();
    ui.DartPluginRegistrant.ensureInitialized();
    await DevicePerformance.detect();

    if (Platform.isAndroid) {
      await MediaStore.ensureInitialized();
    }

    final mediaStore = MediaStore();
    final sdk = await mediaStore.getPlatformSDKInt();
    final permissions = <Permission>[Permission.storage];
    if (sdk >= 33) {
      permissions.add(Permission.audio);
    }
    await permissions.request();
    MediaStore.appFolder = AppConstants.appFolder;

    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    SystemChrome.setSystemUIOverlayStyle(AppSystemUi.darkIconsOverlayStyle);
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitDown,
      DeviceOrientation.portraitUp,
    ]);

    await EasyLocalization.ensureInitialized();
    await Hive.initFlutter();
    await Injection.initCore();

    final settings = Hive.box(HiveBoxes.settings);
    final savedLangCode = settings.get(HiveBoxes.locale);
    final initialLocale =
        savedLangCode is String && savedLangCode.isNotEmpty
            ? Locale(savedLangCode)
            : Locale(ui.window.locale.languageCode);

    return AppBootstrapResult(initialLocale: initialLocale);
  }
}
