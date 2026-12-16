import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

/// Semantic spacing values shared across the app.
class AppSpacing {
  AppSpacing._();

  static double get xxs => 4.w;
  static double get xs => 8.w;
  static double get sm => 12.w;
  static double get md => 16.w;
  static double get lg => 24.w;
  static double get xl => 32.w;

  static double get pageHorizontal => 16.w;
  static double get listHorizontal => 8.w;

  /// Top spacer below a transparent app bar.
  static double get infoContentTop => 90.h;
  static double get backgroundPickerTop => 100.h;

  /// Detail pages (artist / album).
  static double get detailContentTop => 32.h;
  static double get detailContentBottom => 94.h;
  static double get selectionContentBottom => 184.h;
}

/// Reusable [EdgeInsets] presets composed from [AppSpacing].
class AppInsets {
  AppInsets._();

  static EdgeInsets get pageAll => EdgeInsets.all(AppSpacing.pageHorizontal);

  static EdgeInsets get pageHorizontal =>
      EdgeInsets.symmetric(horizontal: AppSpacing.pageHorizontal);

  static EdgeInsets get listAll => EdgeInsets.all(AppSpacing.listHorizontal);

  static EdgeInsets get infoContent =>
      EdgeInsets.all(AppSpacing.pageHorizontal);

  static EdgeInsets get backgroundPicker =>
      EdgeInsets.all(AppSpacing.pageHorizontal);

  static EdgeInsets detailListBottom({required bool selectionMode}) {
    return EdgeInsets.only(
      bottom:
          selectionMode
              ? AppSpacing.selectionContentBottom
              : AppSpacing.detailContentBottom,
    );
  }
}
