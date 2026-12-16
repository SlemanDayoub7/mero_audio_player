import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class AppSnackBar {
  AppSnackBar._();

  static void show(
    BuildContext context,
    String message, {
    bool isError = false,
    SnackBarAction? action,
    Duration duration = const Duration(seconds: 3),
  }) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    final colors = Theme.of(context).colorScheme;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            message,
            style: TextStyle(
              color: isError ? colors.onError : colors.onSurface,
            ),
          ),
          backgroundColor:
              isError ? colors.error : colors.surfaceContainerHighest,
          behavior: SnackBarBehavior.floating,
          duration: duration,
          action: action,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12.r),
          ),
        ),
      );
  }

  static void success(
    BuildContext context,
    String message, {
    SnackBarAction? action,
  }) {
    show(context, message, action: action);
  }

  static void error(BuildContext context, String message) {
    show(context, message, isError: true);
  }
}
