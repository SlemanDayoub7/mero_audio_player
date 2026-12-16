import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class TextStyles {
  static const String fontFamily = 'IBMPlexSans';
  static const List<String> fontFamilyFallback = <String>['IBMPlexSansArabic'];

  static TextStyle _style(double fontSize, FontWeight fontWeight) {
    return TextStyle(
      fontFamily: fontFamily,
      fontFamilyFallback: fontFamilyFallback,
      fontSize: fontSize,
      fontWeight: fontWeight,
    );
  }

  // Display
  static final TextStyle displayLarge = _style(32.sp, FontWeight.w700);
  static final TextStyle displayMedium = _style(28.sp, FontWeight.w500);
  static final TextStyle displaySmall = _style(24.sp, FontWeight.w400);

  // Headline
  static final TextStyle headlineLarge = _style(22.sp, FontWeight.w700);
  static final TextStyle headlineMedium = _style(20.sp, FontWeight.w500);
  static final TextStyle headlineSmall = _style(18.sp, FontWeight.w400);

  // Title
  static final TextStyle titleLarge = _style(20.sp, FontWeight.w700);
  static final TextStyle titleMedium = _style(18.sp, FontWeight.w500);
  static final TextStyle titleSmall = _style(16.sp, FontWeight.w400);

  // Body
  static final TextStyle bodyLarge = _style(16.sp, FontWeight.w400);
  static final TextStyle bodyMedium = _style(14.sp, FontWeight.w400);
  static final TextStyle bodySmall = _style(12.sp, FontWeight.w400);

  // Label
  static final TextStyle labelLarge = _style(14.sp, FontWeight.w500);
  static final TextStyle labelMedium = _style(12.sp, FontWeight.w500);
  static final TextStyle labelSmall = _style(10.sp, FontWeight.w400);

  // Prebuilt TextTheme for ThemeData.
  static final TextTheme textTheme = TextTheme(
    displayLarge: displayLarge,
    displayMedium: displayMedium,
    displaySmall: displaySmall,
    headlineLarge: headlineLarge,
    headlineMedium: headlineMedium,
    headlineSmall: headlineSmall,
    titleLarge: titleLarge,
    titleMedium: titleMedium,
    titleSmall: titleSmall,
    bodyLarge: bodyLarge,
    bodyMedium: bodyMedium,
    bodySmall: bodySmall,
    labelLarge: labelLarge,
    labelMedium: labelMedium,
    labelSmall: labelSmall,
  );
}
