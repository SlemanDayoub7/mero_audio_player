import 'package:flutter/material.dart';

import 'package:mero_audio_player/features/settings/presentation/pages/change_background/change_background_page.dart';

/// مكوّن سحب للتحديث موحّد يعتمد على لون الخلفية واللون التمييزي للثيم،
/// بدل تكرار `color: Colors.white` و `backgroundColor` في كل صفحة.
class AppRefreshIndicator extends StatelessWidget {
  final Widget child;
  final Future<void> Function() onRefresh;
  const AppRefreshIndicator({
    super.key,
    required this.child,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return RefreshIndicator(
      onRefresh: onRefresh,
      color: scheme.primary,
      backgroundColor: globalBackgroundColor ?? scheme.surface,
      displacement: 20,
      child: child,
    );
  }
}
