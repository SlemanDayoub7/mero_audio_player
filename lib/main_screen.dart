import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:mero_audio_player/core/constants/app_constants.dart';
import 'package:mero_audio_player/core/extensions/theme_extensions.dart';
import 'package:mero_audio_player/core/performance/device_performance.dart';
import 'package:mero_audio_player/core/themes/app_background_image.dart';
import 'package:mero_audio_player/core/themes/app_system_ui.dart';
import 'package:mero_audio_player/core/themes/text_styles.dart';
import 'package:mero_audio_player/core/widgets/app_drawer.dart';
import 'package:mero_audio_player/features/settings/presentation/pages/info/about_us_page.dart';
import 'package:mero_audio_player/features/settings/presentation/pages/change_background/change_background_page.dart';
import 'package:mero_audio_player/features/music_library/presentation/pages/albums/albums_list_page.dart';
import 'package:mero_audio_player/features/music_library/presentation/pages/artists/artists_list_page.dart';
import 'package:mero_audio_player/features/music_library/presentation/pages/audios/audios_page.dart';
import 'package:mero_audio_player/features/playlist/presentation/pages/playlist_page.dart';
import 'package:mero_audio_player/features/audio_player/presentation/widgets/current_audio_widget.dart';
import 'package:mero_audio_player/features/settings/presentation/pages/info/privacy_policy_page.dart';
import 'package:mero_audio_player/generated/codegen_loader.g.dart';
import 'package:mero_audio_player/core/services/update_service.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  int _selectedIndex = 0;
  final _scaffoldKey = GlobalKey<ScaffoldState>();

  final List<Widget?> _builtPages = List<Widget?>.filled(
    4,
    null,
    growable: false,
  );

  @override
  void initState() {
    super.initState();
    _builtPages[0] = AudiosPage();
    _tabController = TabController(length: _builtPages.length, vsync: this);
    _tabController.addListener(() {
      final index = _tabController.index;
      if (index == _selectedIndex) return;
      setState(() {
        _selectedIndex = index;
        _ensurePage(index);
      });
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      UpdateService(
        context: context,
        googleDriveFileId: AppConstants.updateFileId,
      ).checkForUpdate();
    });
  }

  void _ensurePage(int index) {
    if (_builtPages[index] != null) return;
    _builtPages[index] = switch (index) {
      0 => AudiosPage(),
      1 => const PlaylistPage(),
      2 => const ArtistListPage(),
      _ => const AlbumsListPage(),
    };
  }

  void _selectTab(int index) {
    if (index < 0 || index >= _builtPages.length) return;
    if (index == _selectedIndex && _builtPages[index] != null) return;

    setState(() {
      _selectedIndex = index;
      _ensurePage(index);
    });

    if (_tabController.index != index) {
      if (DevicePerformance.reducedMotion) {
        _tabController.index = index;
      } else {
        _tabController.animateTo(
          index,
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOut,
        );
      }
    }
  }

  void _openPage(Widget page) {
    _scaffoldKey.currentState?.closeDrawer();
    Navigator.push(context, MaterialPageRoute(builder: (_) => page));
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  String _tabLabel(int index) {
    switch (index) {
      case 0:
        return LocaleKeys.audio.tr();
      case 1:
        return LocaleKeys.playlists.tr();
      case 2:
        return LocaleKeys.artists.tr();
      default:
        return LocaleKeys.albums.tr();
    }
  }

  @override
  Widget build(BuildContext context) {
    final insets = MediaQuery.paddingOf(context);
    return Scaffold(
      key: _scaffoldKey,
      drawer: AppDrawer(
        onChangeBackground: () => _openPage(const ChangeBackgroundPage()),
        onPrivacyPolicy: () => _openPage(const PrivacyPolicyPage()),
        onAboutUs: () => _openPage(const AboutUsPage()),
      ),
      extendBodyBehindAppBar: true,
      resizeToAvoidBottomInset: false,
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shadowColor: Colors.transparent,
        scrolledUnderElevation: 0,
        systemOverlayStyle: AppSystemUi.overlayStyle,
        toolbarHeight: 0,
        bottom: PreferredSize(
          preferredSize: Size.fromHeight(85.h),
          child: Column(
            children: [
              SizedBox(
                height: 25.h,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    context.emptySizedWidthMedium,
                    Text(
                      AppConstants.appTitle,
                      style: TextStyles.displayMedium.copyWith(
                        color: Colors.white,
                      ),
                    ),
                    const Spacer(),
                    InkWell(
                      onTap: () => _scaffoldKey.currentState?.openDrawer(),
                      child: Icon(
                        Icons.settings,
                        color: Colors.white,
                        size: 25.sp,
                      ),
                    ),
                    context.emptySizedWidthMedium,
                  ],
                ),
              ),
              TabBar(
                isScrollable: true,
                controller: _tabController,
                indicatorPadding: EdgeInsets.zero,
                padding: EdgeInsets.only(left: 15.w, right: 15.w, bottom: 5.h),
                indicatorColor: Colors.white,
                labelColor: Colors.white,
                dividerColor: Colors.transparent,
                indicatorWeight: 1.sp,
                unselectedLabelColor: Colors.white70,
                tabAlignment: TabAlignment.start,
                labelPadding: EdgeInsetsDirectional.only(end: 35.w),
                labelStyle: TextStyles.titleLarge,
                unselectedLabelStyle: TextStyles.titleMedium,
                tabs: List.generate(
                  _builtPages.length,
                  (index) => Tab(text: _tabLabel(index)),
                ),
              ),
            ],
          ),
        ),
      ),
      body: Stack(
        children: [
          const Positioned.fill(child: AppBackgroundImage()),
          Padding(
            padding: EdgeInsets.only(
              top: insets.top + 98.h,
              bottom: insets.bottom + 94.h,
            ),
            child: GestureDetector(
              onHorizontalDragEnd: (details) {
                final velocity = details.primaryVelocity;
                if (velocity == null) return;
                if (velocity > 0 && _selectedIndex > 0) {
                  _selectTab(_selectedIndex - 1);
                } else if (velocity < 0 &&
                    _selectedIndex < _builtPages.length - 1) {
                  _selectTab(_selectedIndex + 1);
                }
              },
              child: IndexedStack(
                index: _selectedIndex,
                children: List.generate(
                  _builtPages.length,
                  (i) => _builtPages[i] ?? const SizedBox.shrink(),
                ),
              ),
            ),
          ),
          const Align(
            alignment: Alignment.bottomCenter,
            child: SafeArea(
              top: false,
              child: RepaintBoundary(child: CurrentAudioWidget()),
            ),
          ),
        ],
      ),
    );
  }
}
