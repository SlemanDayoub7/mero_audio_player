import 'package:flutter/material.dart';
import 'package:mero_audio_player/core/themes/app_theme.dart';
import 'package:mero_audio_player/features/settings/presentation/pages/change_background/change_background_page.dart';

class AppGradientBackground extends StatelessWidget {
  final bool? isForPlayer;
  const AppGradientBackground({super.key, this.isForPlayer = false});

  @override
  Widget build(BuildContext context) {
    final isDark = themeModeNotifier.value == ThemeMode.dark;
    final base = globalBackgroundColor ?? Colors.black;
    final colors = isDark
        ? [base.withOpacity(0.9), base.withOpacity(0.6), base.withOpacity(0.3)]
        : [
            const Color(0xFFF4F4F6),
            const Color(0xFFE8E8EC),
            Colors.white,
          ];
    final gradient =
        isForPlayer!
            ? LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  colors.last,
                  colors.first,
                ],
              )
            : LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: colors,
              );
    return Container(decoration: BoxDecoration(gradient: gradient));
  }
}
