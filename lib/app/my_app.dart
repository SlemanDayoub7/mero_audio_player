import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:mero_audio_player/core/background/background_cubit.dart';
import 'package:mero_audio_player/core/background/background_settings.dart';
import 'package:mero_audio_player/core/constants/app_constants.dart';
import 'package:mero_audio_player/core/di/providers.dart';
import 'package:mero_audio_player/core/localization/locale_cubit.dart';
import 'package:mero_audio_player/core/themes/app_theme.dart';
import 'package:mero_audio_player/features/splash/splash_page.dart';

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: getProviders(context),
      child: BlocBuilder<LocaleCubit, Locale>(
        builder: (context, locale) {
          return BlocBuilder<BackgroundCubit, BackgroundSettings>(
            builder: (context, background) {
              return MediaQuery(
                data: MediaQuery.of(context).copyWith(textScaleFactor: 0.75),
                child: ScreenUtilInit(
                  designSize: const Size(402, 874),
                  minTextAdapt: true,
                  splitScreenMode: true,
                  builder: (context, child) {
                    return MaterialApp(
                      debugShowCheckedModeBanner: false,
                      title: AppConstants.appTitle,
                      supportedLocales: context.supportedLocales,
                      localizationsDelegates: context.localizationDelegates,
                      locale: locale,
                      theme: AppTheme.dark(background.color),
                      home: const SplashPage(),
                    );
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}
