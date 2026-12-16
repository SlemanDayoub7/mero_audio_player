import 'package:flutter/material.dart';

import 'package:mero_audio_player/core/themes/text_styles.dart';

class AppPageAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final List<Widget>? actions;
  final Color backgroundColor;
  final Color iconColor;
  final TextStyle? titleTextStyle;
  final double elevation;
  final bool centerTitle;
  final Widget? leading;
  final bool automaticallyImplyLeading;

  const AppPageAppBar({
    super.key,
    required this.title,
    this.actions,
    this.backgroundColor = Colors.transparent,
    this.iconColor = Colors.white,
    this.titleTextStyle,
    this.elevation = 0,
    this.centerTitle = false,
    this.leading,
    this.automaticallyImplyLeading = true,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      elevation: elevation,
      scrolledUnderElevation: 0,
      shadowColor: Colors.transparent,
      backgroundColor: backgroundColor,
      iconTheme: IconThemeData(color: iconColor),
      centerTitle: centerTitle,
      leading: leading,
      automaticallyImplyLeading: automaticallyImplyLeading,
      title: Text(
        title,
        style:
            titleTextStyle ?? TextStyles.titleLarge.copyWith(color: iconColor),
      ),
      actions: actions,
    );
  }
}
