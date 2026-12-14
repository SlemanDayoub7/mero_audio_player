import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:mero_audio_player/core/extensions/theme_extensions.dart';
import 'package:mero_audio_player/core/themes/text_styles.dart';
import 'package:mero_audio_player/generated/codegen_loader.g.dart';

class AppNoDataText extends StatelessWidget {
  final String? text;
  const AppNoDataText({super.key, this.text});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 84.r,
            height: 84.r,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: context.colors.surfaceContainerHighest.withOpacity(0.5),
            ),
            child: Icon(
              Icons.queue_music_rounded,
              size: 40.sp,
              color: context.colors.primary,
            ),
          ),
          context.emptySizedHeightMedium,
          Text(
            text ?? LocaleKeys.noResults.tr(),
            textAlign: TextAlign.center,
            style: TextStyles.headlineMedium.copyWith(
              color: Colors.white.withOpacity(0.85),
            ),
          ),
        ],
      ),
    );
  }
}
