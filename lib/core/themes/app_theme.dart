import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:mero_audio_player/core/themes/app_system_ui.dart';
import 'package:mero_audio_player/core/themes/text_styles.dart';

/// Extracts an accent that stays readable on a dark background.
Color syntheticAccent(Color bg) {
  final hsl = HSLColor.fromColor(bg);
  return HSLColor.fromAHSL(1, (hsl.hue + 38) % 360, 0.85, 0.72).toColor();
}

/// Builds a dark [ColorScheme] adapting to the user-selected background.
ColorScheme buildColorScheme(Color background) {
  final accent = syntheticAccent(background);
  final surface = Color.alphaBlend(Colors.white.withOpacity(0.06), background);
  final surfaceHigh = Color.alphaBlend(
    Colors.white.withOpacity(0.10),
    background,
  );
  return ColorScheme.dark(
    primary: accent,
    onPrimary: Colors.black,
    secondary: accent,
    onSecondary: Colors.black,
    surface: surface,
    onSurface: Colors.white,
    surfaceContainerHighest: surfaceHigh,
    onSurfaceVariant: Colors.white70,
    error: const Color(0xFFCF6679),
    onError: Colors.black,
    outline: Colors.white24,
  );
}

class AppTheme {
  AppTheme._();

  /// The only theme in the app: dark and adapted to the current background.
  static ThemeData dark(Color background) {
    final scheme = buildColorScheme(background);
    final surface = scheme.surface;
    final surfaceHigh = scheme.surfaceContainerHighest;
    final accent = scheme.primary;
    final onSurface = scheme.onSurface;
    final muted = scheme.onSurfaceVariant;

    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      fontFamily: TextStyles.fontFamily,
      fontFamilyFallback: TextStyles.fontFamilyFallback,
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: ZoomPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        },
      ),
    );

    return base.copyWith(
      scaffoldBackgroundColor: Colors.transparent,
      splashColor: onSurface.withOpacity(0.08),
      highlightColor: onSurface.withOpacity(0.04),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        shadowColor: Colors.transparent,
        centerTitle: true,
        iconTheme: IconThemeData(color: onSurface),
        titleTextStyle: TextStyles.titleLarge.copyWith(color: onSurface),
        systemOverlayStyle: AppSystemUi.overlayStyle,
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: onSurface,
        unselectedLabelColor: muted,
        indicatorColor: accent,
        dividerColor: Colors.transparent,
        labelStyle: TextStyle(
          fontFamily: TextStyles.fontFamily,
          fontFamilyFallback: TextStyles.fontFamilyFallback,
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
        unselectedLabelStyle: TextStyle(
          fontFamily: TextStyles.fontFamily,
          fontFamilyFallback: TextStyles.fontFamilyFallback,
          fontSize: 15,
          fontWeight: FontWeight.w400,
        ),
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16.r),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surfaceHigh,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20.r),
        ),
      ),
      bannerTheme: MaterialBannerThemeData(
        backgroundColor: surfaceHigh,
        surfaceTintColor: Colors.transparent,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: Colors.transparent,
        modalBackgroundColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
        ),
      ),
      drawerTheme: DrawerThemeData(
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      dividerTheme: const DividerThemeData(color: Colors.white12, thickness: 1),
      iconTheme: IconThemeData(color: onSurface),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: accent,
        selectionColor: accent.withOpacity(0.4),
        selectionHandleColor: accent,
      ),
      inputDecorationTheme: InputDecorationTheme(
        hintStyle: TextStyle(color: muted.withOpacity(0.7)),
        filled: true,
        fillColor: Colors.white.withOpacity(0.08),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16.r),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16.r),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16.r),
          borderSide: BorderSide(color: accent, width: 1.5),
        ),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: accent,
        thumbColor: accent,
        inactiveTrackColor: Colors.white24,
        overlayColor: accent.withOpacity(0.15),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? accent : null,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) =>
              states.contains(WidgetState.selected)
                  ? accent.withOpacity(0.5)
                  : Colors.white24,
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: accent),
      popupMenuTheme: PopupMenuThemeData(
        color: surfaceHigh,
        textStyle: TextStyle(color: onSurface),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12.r),
        ),
      ),
    );
  }
}
