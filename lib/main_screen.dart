import 'dart:io';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:mero_audio_player/core/constants/app_constants.dart';
import 'package:mero_audio_player/core/extensions/theme_extensions.dart';
import 'package:mero_audio_player/core/themes/text_styles.dart';
import 'package:mero_audio_player/core/widgets/app_drawer.dart';
import 'package:mero_audio_player/core/widgets/app_gradient_background.dart';
import 'package:mero_audio_player/features/settings/presentation/pages/info/about_us_page.dart';
import 'package:mero_audio_player/features/settings/presentation/pages/change_background/change_background_page.dart';
import 'package:mero_audio_player/features/music_library/presentation/pages/albums/albums_list_page.dart';
import 'package:mero_audio_player/features/music_library/presentation/pages/artists/artists_list_page.dart';
import 'package:mero_audio_player/features/music_library/presentation/pages/audios/audios_page.dart';
import 'package:mero_audio_player/features/playlist/presentation/pages/playlist_page.dart';
import 'package:mero_audio_player/features/audio_player/presentation/widgets/current_audio_widget.dart';
import 'package:mero_audio_player/features/audio_player/presentation/bloc/audio_player/audio_player_bloc.dart';
import 'package:mero_audio_player/features/lyrics/presentation/bloc/lyrics_bloc.dart';
import 'package:mero_audio_player/features/lyrics/presentation/bloc/lyrics_event.dart';
import 'package:mero_audio_player/features/lyrics/presentation/pages/lyrics_page.dart';
import 'package:mero_audio_player/features/lyrics/presentation/widgets/lyrics_fab_button.dart';
import 'package:mero_audio_player/features/settings/presentation/pages/info/privacy_policy_page.dart';
import 'package:mero_audio_player/generated/codegen_loader.g.dart';
import 'core/services/update_service.dart';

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
  final String googleDriveFileId = '1FEjXRUOc9DvkbxYl5Vpn-PpqJcV4jbVz';

  final List<Widget?> _builtPages = List<Widget?>.filled(
    4,
    null,
    growable: false,
  );

  final List<({IconData icon, String label})> _tabs = [
    (icon: Icons.library_music_outlined, label: ''),
    (icon: Icons.queue_music_outlined, label: ''),
    (icon: Icons.person_outline, label: ''),
    (icon: Icons.album_outlined, label: ''),
  ];

  @override
  void initState() {
    super.initState();
    // Only the songs tab is built at startup; the other tabs are built on first open.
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
        googleDriveFileId: googleDriveFileId,
      ).checkForUpdate();
    });
  }

  /// Builds a tab page once, on its first visit.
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
      _tabController.animateTo(
        index,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOut,
      );
    }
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

  /// Opens the lyrics page for the song that is currently playing.
  void _showLyrics() {
    final currentSong = context.read<AudioPlayerBloc>().state.current;

    if (currentSong == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(LocaleKeys.noSongPlaying.tr()),
          duration: const Duration(seconds: 2),
        ),
      );
      return;
    }

    final duration = Duration(milliseconds: currentSong.duration ?? 0);

    context.read<LyricsBloc>().add(
      FetchLyricsEvent(
        title: currentSong.title,
        artist: currentSong.artistOrUnknown,
        duration: duration,
      ),
    );

    Navigator.push(
      context,
      MaterialPageRoute(
        builder:
            (context) => LyricsPage(
              songTitle: currentSong.title,
              songArtist: currentSong.artistOrUnknown,
              songDuration: duration,
            ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final onSurface = context.onSurface;
    final scheme = context.colors;
    return SafeArea(
      top: false,
      bottom: true,
      child: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          image:
              globalBackgroundImagePath != null
                  ? DecorationImage(
                    image:
                        (globalBackgroundImagePath ?? '').contains('assets')
                            ? AssetImage(globalBackgroundImagePath ?? '')
                            : FileImage(File(globalBackgroundImagePath!)),
                    fit: BoxFit.cover,
                  )
                  : null,
          gradient: gradientFromColor(globalBackgroundColor ?? Colors.black),
        ),
        child: Scaffold(
          key: _scaffoldKey,
          drawer: AppDrawer(
            onChangeBackground:
                () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => ChangeBackgroundPage(),
                  ),
                ),
            onPrivacyPolicy:
                () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => PrivacyPolicyPage()),
                ),
            onAboutUs:
                () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => AboutUsPage()),
                ),
          ),
          extendBodyBehindAppBar: true,
          resizeToAvoidBottomInset: false,
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            shadowColor: Colors.transparent,
            scrolledUnderElevation: 0,
            toolbarHeight: 0,
            bottom: PreferredSize(
              preferredSize: Size.fromHeight(96.h),
              child: Column(
                children: [
                  // ===== Header =====
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16.w),
                    child: Row(
                      children: [
                        // Side drawer
                        _HeaderIconButton(
                          icon: Icons.menu_rounded,
                          onTap: () => _scaffoldKey.currentState?.openDrawer(),
                        ),
                        const Spacer(),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              AppConstants.appTitle,
                              style: TextStyles.titleLarge.copyWith(
                                color: onSurface,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              LocaleKeys.audio.tr(),
                              style: TextStyles.labelSmall.copyWith(
                                color: context.onSurfaceMuted,
                                letterSpacing: 4,
                              ),
                            ),
                          ],
                        ),
                        const Spacer(),
                        // Settings button
                        _HeaderIconButton(
                          icon: Icons.tune_rounded,
                          onTap: () => _scaffoldKey.currentState?.openDrawer(),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 12.h),

                  // ===== Segmented tabs =====
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16.w),
                    child: Container(
                      height: 44.h,
                      padding: EdgeInsets.all(4.r),
                      decoration: BoxDecoration(
                        color: context.surfaceTone,
                        borderRadius: BorderRadius.circular(22.r),
                      ),
                      child: TabBar(
                        controller: _tabController,
                        dividerColor: Colors.transparent,
                        indicatorSize: TabBarIndicatorSize.tab,
                        // Animated indicator inside each tab
                        indicator: BoxDecoration(
                          color: scheme.primary.withOpacity(
                            Theme.of(context).brightness == Brightness.light
                                ? 0.90
                                : 0.28,
                          ),
                          borderRadius: BorderRadius.circular(18.r),
                        ),
                        indicatorWeight: 0,
                        labelColor: Colors.white,
                        unselectedLabelColor: context.onSurfaceMuted,
                        labelStyle: TextStyles.labelLarge.copyWith(
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                        unselectedLabelStyle: TextStyles.labelLarge.copyWith(
                          color: context.onSurfaceMuted,
                        ),
                        tabs: List.generate(
                          _tabs.length,
                          (i) => Tab(
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Icon(
                                  _tabs[i].icon,
                                  size: 15.sp,
                                  color:
                                      _selectedIndex == i
                                          ? Colors.white
                                          : context.onSurfaceMuted,
                                ),
                                SizedBox(width: 4.w),
                                Flexible(
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(_tabLabel(i)),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: 10.h),
                ],
              ),
            ),
          ),
          body: Stack(
            children: [
              AppGradientBackground(),
              Padding(
                padding: EdgeInsets.only(top: 112.h, bottom: 94.h),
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
              Align(
                alignment: Alignment.bottomCenter,
                child: CurrentAudioWidget(),
              ),
            ],
          ),
          // Lyrics FAB Button
          floatingActionButton: LyricsFABButton(
            onPressed: _showLyrics,
            isLoading: false,
          ),
          floatingActionButtonLocation: FloatingActionButtonLocation.endDocked,
        ),
      ),
    );
  }
}

class _HeaderIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _HeaderIconButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12.r),
      child: Container(
        width: 40.w,
        height: 40.w,
        decoration: BoxDecoration(
          color: context.surfaceTone,
          borderRadius: BorderRadius.circular(12.r),
        ),
        child: Icon(icon, size: 22.sp, color: context.onSurface),
      ),
    );
  }
}
