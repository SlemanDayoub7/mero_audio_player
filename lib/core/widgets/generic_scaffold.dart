import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:mero_audio_player/core/themes/app_system_ui.dart';

class GenericScaffold extends StatelessWidget {
  final PreferredSizeWidget? appBar;
  final Widget? body;
  final Widget? background;
  final Widget? drawer;
  final Widget? floatingActionButton;
  final Widget? bottomNavigationBar;
  final GlobalKey<ScaffoldState>? scaffoldKey;
  final bool extendBodyBehindAppBar;
  final bool extendBody;
  final bool resizeToAvoidBottomInset;
  final Color backgroundColor;
  final bool safeArea;
  final bool safeAreaTop;
  final bool safeAreaBottom;
  final bool safeAreaLeft;
  final bool safeAreaRight;
  final bool maintainBottomViewPadding;
  final SystemUiOverlayStyle? systemOverlayStyle;

  const GenericScaffold({
    super.key,
    this.appBar,
    this.body,
    this.background,
    this.drawer,
    this.floatingActionButton,
    this.bottomNavigationBar,
    this.scaffoldKey,
    this.extendBodyBehindAppBar = false,
    this.extendBody = false,
    this.resizeToAvoidBottomInset = true,
    this.backgroundColor = Colors.transparent,
    this.safeArea = true,
    this.safeAreaTop = false,
    this.safeAreaBottom = true,
    this.safeAreaLeft = true,
    this.safeAreaRight = true,
    this.maintainBottomViewPadding = false,
    this.systemOverlayStyle,
  });

  @override
  Widget build(BuildContext context) {
    final scaffold = Scaffold(
      key: scaffoldKey,
      extendBodyBehindAppBar: extendBodyBehindAppBar,
      extendBody: extendBody,
      resizeToAvoidBottomInset: resizeToAvoidBottomInset,
      backgroundColor: backgroundColor,
      appBar: appBar,
      drawer: drawer,
      floatingActionButton: floatingActionButton,
      bottomNavigationBar: bottomNavigationBar,
      body: body,
    );

    Widget content = scaffold;
    if (safeArea) {
      content = SafeArea(
        top: safeAreaTop,
        bottom: safeAreaBottom,
        left: safeAreaLeft,
        right: safeAreaRight,
        maintainBottomViewPadding: maintainBottomViewPadding,
        child: content,
      );
    }

    if (background != null) {
      content = Stack(fit: StackFit.expand, children: [background!, content]);
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: systemOverlayStyle ?? AppSystemUi.overlayStyle,
      child: content,
    );
  }
}
