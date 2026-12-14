import 'package:flutter/material.dart';

/// Shared background gradients.
abstract final class AppGradients {
  static LinearGradient background(Color color) => LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      color.withOpacity(0.9),
      color.withOpacity(0.6),
      color.withOpacity(0.3),
    ],
  );

  static LinearGradient player(Color color) => LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [color.withOpacity(0.3), color.withOpacity(0.9)],
  );
}
