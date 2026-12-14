import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:mero_audio_player/features/settings/presentation/pages/change_background/change_background_page.dart';

/// يستخرج تمييزاً (accent) قابلاً للقراءة على خلفية داكنة.
Color syntheticAccent(Color bg) {
  var hsl = HSLColor.fromColor(bg);
  return HSLColor.fromAHSL(1, (hsl.hue + 38) % 360, 0.85, 0.72).toColor();
}

/// بناء [ColorScheme] داكن متكيّف مع لون الخلفية الديناميكي الذي يختاره
/// المستخدم، بدل الألوان اليدوية المتناثرة.
ColorScheme buildColorScheme(Color background) {
  final accent = syntheticAccent(background);
  final surface =
      Color.alphaBlend(Colors.white.withOpacity(0.06), background);
  final surfaceHigh =
      Color.alphaBlend(Colors.white.withOpacity(0.10), background);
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

/// يُلاحظ تغيّر لون الخلفية ليحدّث [ThemeData] ديناميكياً.
final ValueNotifier<Color> backgroundColorNotifier = ValueNotifier(_currentBg());

/// يُلاحظ وضع الثيم (داكن/فاتح).
final ValueNotifier<ThemeMode> themeModeNotifier =
    ValueNotifier(ThemeMode.dark);

Color _currentBg() => globalBackgroundColor ?? const Color(0xFF121212);

void notifyBackgroundChanged() {
  backgroundColorNotifier.value = _currentBg();
}

/// بناء [ColorScheme] فاتح ناصع متكيّف مع لون الخلفية.
ColorScheme buildColorSchemeLight(Color background) {
  final accent = syntheticAccent(background);
  return ColorScheme.light(
    primary: accent,
    onPrimary: Colors.white,
    secondary: accent,
    onSecondary: Colors.white,
    surface: const Color(0xFFF7F7F7),
    onSurface: const Color(0xFF1A1A1A),
    surfaceContainerHighest: Colors.white,
    onSurfaceVariant: Colors.black54,
    error: const Color(0xFFB3261E),
    onError: Colors.white,
    outline: Colors.black12,
  );
}

class AppTheme {
  AppTheme._();

  /// الثيم الرئيسي المتكيّف مع لون الخلفية الحالي (الوضع الداكن).
  static ThemeData dark(Color background) {
    return _fromScheme(
      buildColorScheme(background),
      isDark: true,
    );
  }

  /// الثيم الفاتح المتكيّف مع لون الخلفية الحالي.
  static ThemeData light(Color background) {
    return _fromScheme(
      buildColorSchemeLight(background),
      isDark: false,
    );
  }

  static ThemeData _fromScheme(
    ColorScheme scheme,
    {
    required bool isDark,
  }) {
    final surface = scheme.surface;
    final surfaceHigh = scheme.surfaceContainerHighest;
    final accent = scheme.primary;
    final onSurface = scheme.onSurface;
    final muted = scheme.onSurfaceVariant;
    final iconColor = onSurface;

    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      fontFamily: 'Changa',
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          // انتقال انسيابي موحّد لكل التنقلات عبر المنصات.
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
        elevation: 0,
        scrolledUnderElevation: 0,
        shadowColor: Colors.transparent,
        iconTheme: IconThemeData(color: iconColor),
        titleTextStyle: TextStyle(
          color: onSurface,
          fontSize: 18,
          fontWeight: FontWeight.w600,
        ),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: onSurface,
        unselectedLabelColor: muted,
        indicatorColor: accent,
        dividerColor: Colors.transparent,
        labelStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        unselectedLabelStyle: const TextStyle(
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
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20.r)),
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
      dividerTheme: DividerThemeData(
        color: isDark ? Colors.white12 : Colors.black12,
        thickness: 1,
      ),
      iconTheme: IconThemeData(color: iconColor),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: accent,
        selectionColor: accent.withOpacity(0.4),
        selectionHandleColor: accent,
      ),
      inputDecorationTheme: InputDecorationTheme(
        hintStyle: TextStyle(color: muted.withOpacity(0.7)),
        filled: true,
        fillColor:
            isDark
                ? Colors.white.withOpacity(0.08)
                : Colors.black.withOpacity(0.05),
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
        inactiveTrackColor: isDark ? Colors.white24 : Colors.black12,
        overlayColor: accent.withOpacity(0.15),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? accent : null,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) =>
              states.contains(WidgetState.selected)
                  ? accent.withOpacity(isDark ? 0.5 : 0.5)
                  : (isDark ? Colors.white24 : Colors.black26),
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
