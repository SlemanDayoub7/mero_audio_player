import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:mero_audio_player/core/widgets/app_gradient_background.dart';
import 'package:mero_audio_player/core/widgets/generic_app_bar.dart';
import 'package:mero_audio_player/core/widgets/generic_scaffold.dart';
import 'package:mero_audio_player/features/music_library/domain/entities/audio_file/audio_file.dart';
import 'package:mero_audio_player/features/playlist/domain/entities/smart_playlist/smart_playlist.dart';
import 'package:mero_audio_player/features/audio_player/domain/entities/recently_played/recently_played_event.dart';
import 'package:mero_audio_player/features/audio_player/presentation/widgets/audio_widget.dart';
import 'package:mero_audio_player/features/audio_player/presentation/widgets/current_audio_widget.dart';
import 'package:mero_audio_player/features/audio_player/presentation/widgets/sort_order_playback_widget.dart';
import 'package:mero_audio_player/core/di/injection.dart';
import 'package:mero_audio_player/generated/codegen_loader.g.dart';

class SmartPlaylistDetailPage extends StatefulWidget {
  final SmartPlaylist smartPlaylist;

  const SmartPlaylistDetailPage({required this.smartPlaylist, super.key});

  @override
  State<SmartPlaylistDetailPage> createState() => _SmartPlaylistDetailPageState();
}

class _SmartPlaylistDetailPageState extends State<SmartPlaylistDetailPage> {
  late List<AudioFile> audios;

  @override
  void initState() {
    super.initState();
    audios = widget.smartPlaylist.audios;
  }

  @override
  Widget build(BuildContext context) {
    return GenericScaffold(
      appBar: GenericAppBar(title: _displayName),
      body: Stack(
        children: [
          AppGradientBackground(),
          Padding(
            padding: EdgeInsets.only(bottom: 100.h, top: 90.h),
            child: Column(
              children: [
                SortOrderPlaybackWidget(showSortOrder: false),
                Expanded(
                  child: ListView.builder(
                    padding: EdgeInsets.zero,
                    itemCount: audios.length,
                    itemBuilder: (context, index) {
                      final audio = audios[index];
                      playSource = PlaySource.smart;
                      currentPlayListName = widget.smartPlaylist.name;
                      return AudioWidget(
                        audio: audio,
                        playSourceL: PlaySource.smart,
                        playListName: widget.smartPlaylist.name,
                        audios: audios,
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: CurrentAudioWidget(),
          ),
        ],
      ),
    );
  }

  String get _displayName {
    final sp = widget.smartPlaylist;
    if (sp.type == SmartPlaylistType.mostPlayed) {
      return LocaleKeys.most_played.tr();
    } else if (sp.type == SmartPlaylistType.recentlyAdded) {
      return LocaleKeys.recently_added.tr();
    }
    return sp.name;
  }
}